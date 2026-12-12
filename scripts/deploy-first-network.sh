#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TOPOLOGY="${ROOT_DIR}/topology/first-network.clab.yml"

command -v containerlab >/dev/null 2>&1 || {
  echo "ERROR: containerlab is not installed or not on PATH." >&2
  exit 1
}

docker info >/dev/null

echo "Deploying ORBIS first dual-stack eBGP topology..."
containerlab deploy --topo "${TOPOLOGY}"
