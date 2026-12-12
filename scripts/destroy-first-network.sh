#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TOPOLOGY="${ROOT_DIR}/topology/first-network.clab.yml"

containerlab destroy --topo "${TOPOLOGY}" --cleanup
