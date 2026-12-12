#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SERVICE_NAME="orbis-host-isolation.service"

run_root() {
  if [[ "${EUID}" -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

if [[ "${EUID}" -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || {
    echo "ERROR: sudo is required to install the systemd service." >&2
    exit 1
  }
  sudo -v
fi

command -v systemctl >/dev/null 2>&1 || {
  echo "ERROR: systemd is not available." >&2
  exit 1
}

if [[ ! -f "${ROOT_DIR}/scripts/apply-host-isolation.sh" ]]; then
  echo "ERROR: apply-host-isolation.sh is missing from ${ROOT_DIR}." >&2
  exit 1
fi

if [[ ! -f "${ROOT_DIR}/systemd/${SERVICE_NAME}" ]]; then
  echo "ERROR: systemd/${SERVICE_NAME} is missing." >&2
  exit 1
fi

run_root install -d -m 0755 /usr/local/sbin
run_root ln -sfn \
  "${ROOT_DIR}/scripts/apply-host-isolation.sh" \
  /usr/local/sbin/orbis-apply-host-isolation
run_root install -m 0644 \
  "${ROOT_DIR}/systemd/${SERVICE_NAME}" \
  "/etc/systemd/system/${SERVICE_NAME}"

run_root systemctl daemon-reload
run_root systemctl enable "${SERVICE_NAME}"
run_root systemctl restart "${SERVICE_NAME}"

echo
echo "ORBIS host-isolation service installed and started."
echo "The service applies rules when the Docker management network exists."
echo "The deployment script also reapplies the policy after each topology deployment."
echo
run_root systemctl --no-pager --full status "${SERVICE_NAME}" || true
