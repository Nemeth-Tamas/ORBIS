#!/usr/bin/env bash
set -euo pipefail

images=(
  "quay.io/frrouting/frr:containerlab-10.7.1"
  "wbitt/network-multitool:3.24.4"
)

for image in "${images[@]}"; do
  echo
  echo "=== Pulling ${image} ==="
  docker pull "${image}"
  echo "--- Registry digest(s) ---"
  docker image inspect --format '{{json .RepoDigests}}' "${image}"
done
