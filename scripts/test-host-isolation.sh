#!/usr/bin/env bash
set -euo pipefail

MGMT_NETWORK="orbis-firstnet-mgmt"
ISOLATION_CHAIN="ORBIS-ISOLATION"

run_root() {
  if [[ "$EUID" -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

read_ipv4_drop_packets() {
  run_root iptables -w 10 -vnxL "$ISOLATION_CHAIN" |
    awk '$3 == "DROP" { total += $1 } END { print total + 0 }'
}

echo "=== ORBIS host forwarding isolation ==="

network_id="$(docker network inspect --format '{{.Id}}' "$MGMT_NETWORK")"
bridge_if="$(docker network inspect --format '{{index .Options "com.docker.network.bridge.name"}}' "$MGMT_NETWORK")"
if [[ -z "$bridge_if" || "$bridge_if" == "<no value>" ]]; then
  bridge_if="br-$(printf '%s' "$network_id" | cut -c1-12)"
fi
gateway="$(docker network inspect --format '{{range .IPAM.Config}}{{if .Gateway}}{{.Gateway}}{{end}}{{end}}' "$MGMT_NETWORK")"

if [[ -z "$gateway" ]]; then
  echo "FAIL: Could not discover the IPv4 gateway for $MGMT_NETWORK." >&2
  exit 1
fi

if ! ip link show dev "$bridge_if" >/dev/null 2>&1; then
  echo "FAIL: Docker bridge $bridge_if does not exist." >&2
  exit 1
fi

for firewall in iptables ip6tables; do
  run_root "$firewall" -w 10 -C DOCKER-USER -j "$ISOLATION_CHAIN" || {
    echo "FAIL: $firewall DOCKER-USER does not jump to $ISOLATION_CHAIN." >&2
    exit 1
  }
  run_root "$firewall" -w 10 -C "$ISOLATION_CHAIN" \
    -i "$bridge_if" ! -o "$bridge_if" -j DROP || {
      echo "FAIL: $firewall is missing the management-bridge egress DROP rule." >&2
      exit 1
    }
  run_root "$firewall" -w 10 -C "$ISOLATION_CHAIN" \
    ! -i "$bridge_if" -o "$bridge_if" -j DROP || {
      echo "FAIL: $firewall is missing the management-bridge ingress DROP rule." >&2
      exit 1
    }
done

echo "PASS: IPv4 and IPv6 forwarding DROP rules are installed."

if ! systemctl is-enabled --quiet orbis-host-isolation.service; then
  echo "FAIL: orbis-host-isolation.service is not enabled for boot." >&2
  exit 1
fi
echo "PASS: host-isolation systemd service is enabled."

CURRENT_NODE=""
cleanup_routes() {
  if [[ -n "$CURRENT_NODE" ]]; then
    docker exec "$CURRENT_NODE" ip route del 1.1.1.1/32 >/dev/null 2>&1 || true
  fi
}
trap cleanup_routes EXIT

host_default="$(ip -4 route show default)"
before="$(read_ipv4_drop_packets)"

for node in \
  clab-orbis-firstnet-customer-novatel \
  clab-orbis-firstnet-customer-fiberlink
do
  existing_route="$(docker exec "$node" ip route show 1.1.1.1/32)"
  if [[ -n "$existing_route" ]]; then
    echo "FAIL: $node already has a test route for 1.1.1.1/32; refusing to overwrite it." >&2
    exit 1
  fi

  CURRENT_NODE="$node"
  docker exec "$node" ip route replace 1.1.1.1/32 via "$gateway" dev eth0

  if docker exec "$node" ping -4 -c 1 -W 2 1.1.1.1 >/dev/null 2>&1; then
    echo "FAIL: $node escaped through the Ubuntu host via $gateway." >&2
    exit 1
  fi

  docker exec "$node" ip route del 1.1.1.1/32
  CURRENT_NODE=""
  echo "PASS: $node cannot use the Ubuntu host as an IPv4 Internet gateway."
done

after="$(read_ipv4_drop_packets)"

if [[ -n "$host_default" ]]; then
  if (( after <= before )); then
    echo "FAIL: Forced host-egress probes failed, but the ORBIS IPv4 DROP counter did not increase." >&2
    exit 1
  fi
  echo "PASS: ORBIS IPv4 DROP counter increased from $before to $after packets."
else
  echo "INFO: Ubuntu has no IPv4 default route; the forced probes had no upstream route to test."
fi

echo "PASS: host forwarding isolation checks completed."
echo "NOTE: This test does not cover host-local INPUT/OUTPUT or Windows/Hyper-V routing."
