#!/usr/bin/env bash
# install.sh - Install hostmand (like netconfd)
# Usage: sudo bash install.sh
# Installs to /opt/hostmand, symlink /usr/local/bin/hostmand,
# installs /etc/systemd/system/hostmand.service

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/hostmand"
SERVICE_FILE="/etc/systemd/system/hostmand.service"

# Main file is "hostmand", fallback to "hostmand.sh" for compat
if [[ -f "${SCRIPT_DIR}/hostmand" ]]; then
  SOURCE="${SCRIPT_DIR}/hostmand"
elif [[ -f "${SCRIPT_DIR}/hostmand.sh" ]]; then
  SOURCE="${SCRIPT_DIR}/hostmand.sh"
else
  echo "File not found: ${SCRIPT_DIR}/hostmand"
  exit 1
fi

echo "Installing hostmand to ${INSTALL_DIR}..."

# sshpass needed for SSH_PASSWORD auto-login
if ! command -v sshpass >/dev/null 2>&1; then
  echo "[WARN] sshpass not found. hostmand connect will still work, but password from .env cannot be used automatically."
  echo "Install: sudo apt install sshpass"
fi

# Must run as root (sudo bash install.sh)
if [[ "${EUID}" -ne 0 ]]; then
  echo "Must run as root. Try:"
  echo "  sudo bash install.sh"
  exit 1
fi

mkdir -p "${INSTALL_DIR}"

# Main binary
cp "${SOURCE}" "${INSTALL_DIR}/hostmand"
chmod +x "${INSTALL_DIR}/hostmand"
echo "Installed: ${INSTALL_DIR}/hostmand"

# Inventory: keep existing, else copy template
if [[ -f "${INSTALL_DIR}/inventory.csv" ]]; then
  echo "Using existing inventory: ${INSTALL_DIR}/inventory.csv"
else
  if [[ -f "${SCRIPT_DIR}/inventory.csv" ]]; then
    cp "${SCRIPT_DIR}/inventory.csv" "${INSTALL_DIR}/inventory.csv"
  else
    printf "hostname,ip,type,port\nserver1,192.168.1.10,server,22\nrouter1,192.168.1.1,router,22\nswitch1,192.168.1.2,switch,22\n" > "${INSTALL_DIR}/inventory.csv"
  fi
  echo "Created: ${INSTALL_DIR}/inventory.csv"
fi

# Migrate old data from ~/hostmand / ~/.hostmand if /opt is empty-ish
for OLD in "${HOME}/hostmand" "${HOME}/.hostmand" /home/*/hostmand; do
  if [[ -f "${OLD}/inventory.csv" ]]; then
    echo "Old data found in ${OLD}, contoh: $(head -n 2 "${OLD}/inventory.csv" | tail -n 1)"
    echo "To migrate manually: cp ${OLD}/inventory.csv ${INSTALL_DIR}/inventory.csv"
    break
  fi
done

# .env: keep existing, else copy example
if [[ -f "${INSTALL_DIR}/.env" ]]; then
  echo "Using existing .env"
  chmod 600 "${INSTALL_DIR}/.env" || true
else
  if [[ -f "${SCRIPT_DIR}/.env.example" ]]; then
    cp "${SCRIPT_DIR}/.env.example" "${INSTALL_DIR}/.env"
    chmod 600 "${INSTALL_DIR}/.env"
    echo "Created: ${INSTALL_DIR}/.env (STATE: SINGLE-USER, 1 user untuk semua perangkat)"
    echo "Edit: SSH_USER and SSH_PASSWORD in ${INSTALL_DIR}/.env"
  fi
fi
echo "Permission .env: 600 (only root can read)"

mkdir -p "${INSTALL_DIR}/backups" "${INSTALL_DIR}/logs"

# Symlink
ln -sf "${INSTALL_DIR}/hostmand" /usr/local/bin/hostmand
echo "Symlink: /usr/local/bin/hostmand -> ${INSTALL_DIR}/hostmand"

# Systemd service (system, like netconfd) - manual activation, no auto enable
if [[ -f "${SCRIPT_DIR}/hostmand.service" ]]; then
  cp "${SCRIPT_DIR}/hostmand.service" "${SERVICE_FILE}"
  echo "Installed: ${SERVICE_FILE}"
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || true
    echo "Systemd reloaded."
    echo "Daemon not enabled yet. Enable manually when ready:"
    echo "  sudo systemctl enable --now hostmand"
  fi
else
  echo "Skipping systemd: hostmand.service not found"
fi

echo ""
echo "Done."
echo "Edit: ${INSTALL_DIR}/.env and ${INSTALL_DIR}/inventory.csv"
echo ""
echo "Next (manual):"
echo "  sudo systemctl enable --now hostmand"
echo "  sudo systemctl status hostmand"
echo "  sudo journalctl -u hostmand -f"
echo "  hostmand status"
