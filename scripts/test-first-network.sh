#!/usr/bin/env bash
set -euo pipefail

NOVATEL="clab-orbis-firstnet-novatel"
FIBERLINK="clab-orbis-firstnet-fiberlink"
CUSTOMER_NOVATEL="clab-orbis-firstnet-customer-novatel"
CUSTOMER_FIBERLINK="clab-orbis-firstnet-customer-fiberlink"

require_running() {
  local name="$1"
  local running
  running="$(docker inspect --format '{{.State.Running}}' "${name}" 2>/dev/null || true)"
  if [[ "${running}" != "true" ]]; then
    echo "FAIL: ${name} is not running. Deploy the topology first." >&2
    exit 1
  fi
}

assert_bgp_established() {
  local node="$1"
  local peer="$2"
  local family="$3"
  local output peer_line state

  output="$(docker exec "${node}" vtysh \
    -c "show bgp ${family} unicast summary" 2>&1)" || {
      echo "FAIL: Could not retrieve ${family} BGP summary from ${node}." >&2
      return 1
    }

  if ! peer_line="$(awk -v peer="${peer}" \
    '$1 == peer { print; found=1 } END { if (!found) exit 1 }' \
    <<<"${output}")"; then
    echo "FAIL: Neighbor ${peer} not found on ${node}." >&2
    printf '%s\n' "${output}" >&2
    return 1
  fi

  state="$(awk '{print $10}' <<<"${peer_line}")"

  if [[ ! "${state}" =~ ^[0-9]+$ ]]; then
    echo "FAIL: BGP session ${node} -> ${peer} is not Established (${state})." >&2
    return 1
  fi

  echo "PASS: ${family} BGP session ${node} -> ${peer} Established (${state} prefixes received)."
}

assert_no_router_default() {
  local node="$1"
  local v4 v6

  v4="$(docker exec "${node}" ip route show default)"
  v6="$(docker exec "${node}" ip -6 route show default)"
  if [[ -n "${v4}" || -n "${v6}" ]]; then
    echo "FAIL: ${node} unexpectedly has a default route." >&2
    printf 'IPv4: %s\nIPv6: %s\n' "${v4}" "${v6}" >&2
    exit 1
  fi
  echo "PASS: ${node} has no IPv4 or IPv6 default route."
}

assert_no_public_egress() {
  local node="$1"
  local label="$2"

  if docker exec "${node}" ping -4 -c 1 -W 2 1.1.1.1 >/dev/null 2>&1; then
    echo "FAIL: ${label} can reach public IPv4 1.1.1.1." >&2
    exit 1
  else
    echo "PASS: ${label} cannot reach public IPv4 1.1.1.1."
  fi

  if docker exec "${node}" ping -6 -c 1 -W 2 2606:4700:4700::1111 >/dev/null 2>&1; then
    echo "FAIL: ${label} can reach public IPv6 2606:4700:4700::1111." >&2
    exit 1
  else
    echo "PASS: ${label} cannot reach public IPv6 2606:4700:4700::1111."
  fi
}

for node in "${NOVATEL}" "${FIBERLINK}" "${CUSTOMER_NOVATEL}" "${CUSTOMER_FIBERLINK}"; do
  require_running "${node}"
done

echo
echo "=== Dual-stack BGP session checks ==="
assert_bgp_established "${NOVATEL}" "10.0.12.1" "ipv4"
assert_bgp_established "${NOVATEL}" "2001:db8:12::1" "ipv6"
assert_bgp_established "${FIBERLINK}" "10.0.12.0" "ipv4"
assert_bgp_established "${FIBERLINK}" "2001:db8:12::" "ipv6"

echo
echo "=== Router default-route checks ==="
assert_no_router_default "${NOVATEL}"
assert_no_router_default "${FIBERLINK}"

echo
echo "=== Learned routes ==="
docker exec "${NOVATEL}" vtysh -c "show ip route 198.18.32.0/24"
docker exec "${NOVATEL}" vtysh -c "show ipv6 route 2001:db8:102:1::/64"
docker exec "${FIBERLINK}" vtysh -c "show ip route 198.18.16.0/24"
docker exec "${FIBERLINK}" vtysh -c "show ipv6 route 2001:db8:101:1::/64"

echo
echo "=== Customer reachability ==="
docker exec "${CUSTOMER_NOVATEL}" ping -4 -c 3 -W 2 198.18.32.10
docker exec "${CUSTOMER_NOVATEL}" ping -6 -c 3 -W 2 2001:db8:102:1::10
docker exec "${CUSTOMER_FIBERLINK}" ping -4 -c 3 -W 2 198.18.16.10
docker exec "${CUSTOMER_FIBERLINK}" ping -6 -c 3 -W 2 2001:db8:101:1::10

echo
echo "=== IPv4 and IPv6 path traces ==="
docker exec "${CUSTOMER_NOVATEL}" traceroute -n -m 5 -w 1 -q 1 198.18.32.10 || true
docker exec "${CUSTOMER_NOVATEL}" traceroute -6 -n -m 5 -w 1 -q 1 2001:db8:102:1::10 || true

echo
echo "=== No accidental public egress from customer nodes ==="
assert_no_public_egress "${CUSTOMER_NOVATEL}" "NovaTel customer"
assert_no_public_egress "${CUSTOMER_FIBERLINK}" "FiberLink customer"

echo
echo "All first-network routing and customer-data-plane checks passed."
echo "Customer routing checks passed; running host forwarding isolation checks."

bash "$(dirname -- "${BASH_SOURCE[0]}")/test-host-isolation.sh"

echo "Windows/Hyper-V isolation, host-local INPUT policy, and the disconnected-WAN test remain separate acceptance gates."
