#!/usr/bin/env bash
set -euo pipefail

CHAIN="ORBIS-ISOLATION"
NETWORKS_CSV="${ORBIS_MANAGEMENT_NETWORKS:-orbis-firstnet-mgmt}"
REQUIRE_NETWORK=0

usage() {
  cat <<'EOF'
Usage: bash scripts/apply-host-isolation.sh [--required]

Apply IPv4 and IPv6 Docker forwarding restrictions to ORBIS management
bridges using the Docker-managed DOCKER-USER chains.

Options:
  --required  Fail if any configured management network is missing.
  --help      Show this help.

Environment:
  ORBIS_MANAGEMENT_NETWORKS  Comma-separated Docker bridge network names.
                             Default: orbis-firstnet-mgmt
EOF
}

while (($#)); do
  case "$1" in
    --required) REQUIRE_NETWORK=1 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

run_root() {
  if [[ "${EUID}" -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

if [[ "${EUID}" -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || {
    echo "ERROR: sudo is required to manage the host firewall." >&2
    exit 1
  }
  sudo -v
fi

command -v docker >/dev/null 2>&1 || {
  echo "ERROR: Docker CLI is not installed." >&2
  exit 1
}

command -v ip >/dev/null 2>&1 || {
  echo "ERROR: iproute2 is not installed." >&2
  exit 1
}

IFS=',' read -r -a NETWORKS <<< "${NETWORKS_CSV}"
BRIDGES=()
MISSING_NETWORKS=()

for network in "${NETWORKS[@]}"; do
  [[ -n "${network}" ]] || continue

  if ! network_id="$(docker network inspect --format '{{.Id}}' "${network}" 2>/dev/null)"; then
    echo "WARN: Docker network '${network}' does not exist yet."
    MISSING_NETWORKS+=("${network}")
    continue
  fi

  driver="$(docker network inspect --format '{{.Driver}}' "${network}")"
  if [[ "${driver}" != "bridge" ]]; then
    echo "ERROR: '${network}' uses driver '${driver}', expected 'bridge'." >&2
    exit 1
  fi

  bridge_if="$(docker network inspect --format '{{index .Options "com.docker.network.bridge.name"}}' "${network}")"
  if [[ -z "${bridge_if}" || "${bridge_if}" == "<no value>" ]]; then
    bridge_if="br-${network_id:0:12}"
  fi

  if ! ip link show dev "${bridge_if}" >/dev/null 2>&1; then
    echo "ERROR: Docker network '${network}' exists, but bridge '${bridge_if}' is missing." >&2
    exit 1
  fi

  if [[ ! " ${BRIDGES[*]} " =~ " ${bridge_if} " ]]; then
    BRIDGES+=("${bridge_if}")
  fi

  echo "Found ${network} -> ${bridge_if}"
done

if (("${#MISSING_NETWORKS[@]}" > 0)) && [[ "${REQUIRE_NETWORK}" -eq 1 ]]; then
  printf 'ERROR: Required ORBIS management network(s) missing: %s\n' \
    "${MISSING_NETWORKS[*]}" >&2
  exit 1
fi

if (("${#BRIDGES[@]}" == 0)); then
  echo "No ORBIS management bridge exists yet; no firewall changes made."
  exit 0
fi

ensure_guard_rules() {
  local firewall="$1"
  local bridge_if="$2"

  # Temporary direct guards keep the boundary closed while the managed
  # ORBIS-ISOLATION chain is created or refreshed.
  if ! run_root "${firewall}" -w 10 -C DOCKER-USER \
      -i "${bridge_if}" ! -o "${bridge_if}" -j DROP 2>/dev/null; then
    run_root "${firewall}" -w 10 -I DOCKER-USER 1 \
      -i "${bridge_if}" ! -o "${bridge_if}" -j DROP
  fi

  if ! run_root "${firewall}" -w 10 -C DOCKER-USER \
      ! -i "${bridge_if}" -o "${bridge_if}" -j DROP 2>/dev/null; then
    run_root "${firewall}" -w 10 -I DOCKER-USER 1 \
      ! -i "${bridge_if}" -o "${bridge_if}" -j DROP
  fi
}

remove_guard_rules() {
  local firewall="$1"
  local bridge_if="$2"

  while run_root "${firewall}" -w 10 -C DOCKER-USER \
      -i "${bridge_if}" ! -o "${bridge_if}" -j DROP 2>/dev/null; do
    run_root "${firewall}" -w 10 -D DOCKER-USER \
      -i "${bridge_if}" ! -o "${bridge_if}" -j DROP
  done

  while run_root "${firewall}" -w 10 -C DOCKER-USER \
      ! -i "${bridge_if}" -o "${bridge_if}" -j DROP 2>/dev/null; do
    run_root "${firewall}" -w 10 -D DOCKER-USER \
      ! -i "${bridge_if}" -o "${bridge_if}" -j DROP
  done
}

apply_family() {
  local firewall="$1"

  run_root "${firewall}" -w 10 -S DOCKER-USER >/dev/null 2>&1 || {
    echo "ERROR: ${firewall} has no DOCKER-USER chain. Is Docker using its iptables firewall backend?" >&2
    exit 1
  }

  for bridge_if in "${BRIDGES[@]}"; do
    ensure_guard_rules "${firewall}" "${bridge_if}"
  done

  if ! run_root "${firewall}" -w 10 -S "${CHAIN}" >/dev/null 2>&1; then
    run_root "${firewall}" -w 10 -N "${CHAIN}"
  fi

  run_root "${firewall}" -w 10 -F "${CHAIN}"

  for bridge_if in "${BRIDGES[@]}"; do
    # Block packets routed out of the management bridge.
    run_root "${firewall}" -w 10 -A "${CHAIN}" \
      -i "${bridge_if}" ! -o "${bridge_if}" -j DROP

    # Block packets routed into the management bridge.
    run_root "${firewall}" -w 10 -A "${CHAIN}" \
      ! -i "${bridge_if}" -o "${bridge_if}" -j DROP
  done

  run_root "${firewall}" -w 10 -A "${CHAIN}" -j RETURN

  # Put the ORBIS policy first in DOCKER-USER.
  while run_root "${firewall}" -w 10 -C DOCKER-USER -j "${CHAIN}" 2>/dev/null; do
    run_root "${firewall}" -w 10 -D DOCKER-USER -j "${CHAIN}"
  done
  run_root "${firewall}" -w 10 -I DOCKER-USER 1 -j "${CHAIN}"

  # Remove the temporary direct guards only after the managed chain is live.
  for bridge_if in "${BRIDGES[@]}"; do
    remove_guard_rules "${firewall}" "${bridge_if}"
  done
}

echo
echo "Applying ORBIS forwarding isolation to: ${BRIDGES[*]}"
apply_family iptables
apply_family ip6tables

echo
echo "PASS: ORBIS IPv4 and IPv6 forwarding isolation rules installed."
echo "The policy blocks forwarded traffic entering or leaving the management bridge."
echo "It does not filter same-bridge traffic or host-local INPUT/OUTPUT traffic."
