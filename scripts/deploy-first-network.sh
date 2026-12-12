#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TOPOLOGY="${ROOT_DIR}/topology/first-network.clab.yml"

cd "${ROOT_DIR}"

command -v containerlab >/dev/null 2>&1 || {
    echo "ERROR: Containerlab is not installed."
    exit 1
}

docker info >/dev/null

echo "=================================="
echo " ORBIS - FIRST INTERNET"
echo "=================================="
echo
echo "Deploying NovaTel AS65101"
echo "Deploying FiberLink AS65102"
echo "Dual-stack eBGP"
echo

containerlab deploy --topo "${TOPOLOGY}"

echo
echo "Applying host forwarding isolation..."
bash "${ROOT_DIR}/scripts/apply-host-isolation.sh" --required