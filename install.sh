#!/usr/bin/env bash
# One-shot installer for a Raspberry Pi (Raspberry Pi OS Lite, Bookworm or Trixie, 64- or 32-bit).
#   sudo ./install.sh                 server + hotspot (recommended)
#   sudo ./install.sh --dns-only      server + DNS redirect on your existing LAN (see README)
#   sudo ./install.sh --no-network    server only
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/scripts/lib.sh"
MODE=hotspot
for a in "$@"; do case "$a" in
  --dns-only) MODE=dns;; --no-network) MODE=none;; --hotspot) MODE=hotspot;;
  -h|--help) sed -n '2,6p' "$0"; exit 0;; *) die "unknown option $a";; esac; done
need_root
load_env
if [ -r /etc/os-release ]; then log "OS: $(. /etc/os-release && echo "${PRETTY_NAME:-unknown}")"; fi

log "Installing packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q git python3 python3-venv python3-pip python3-dev build-essential curl dnsutils network-manager dnsmasq-base

mkdir -p /etc/picobrew
[ -f /etc/picobrew/pi.env ] || cp "$REPO_DIR/config/pi.env.example" /etc/picobrew/pi.env

id "$SERVICE_USER" >/dev/null 2>&1 || useradd --system --home-dir "$PREFIX" --shell /usr/sbin/nologin "$SERVICE_USER"
"$REPO_DIR/scripts/install-server.sh"

# keep a copy of the repo scripts where the backup service can find them
REPO_INSTALL_DIR=/opt/picobrew-pi-cloud
if [ "$REPO_DIR" != "$REPO_INSTALL_DIR" ]; then rm -rf "$REPO_INSTALL_DIR"; cp -r "$REPO_DIR" "$REPO_INSTALL_DIR"; fi
export REPO_INSTALL_DIR
render "$REPO_DIR/config/picobrew-server.service" > /etc/systemd/system/picobrew-server.service
render "$REPO_DIR/config/picobrew-backup.service" > /etc/systemd/system/picobrew-backup.service
cp "$REPO_DIR/config/picobrew-backup.timer" /etc/systemd/system/picobrew-backup.timer
systemctl daemon-reload
systemctl enable --now picobrew-server picobrew-backup.timer

case "$MODE" in
  hotspot) "$REPO_DIR/scripts/setup-hotspot.sh";;
  dns)     "$REPO_DIR/scripts/setup-dns-redirect.sh";;
  *) ;;
esac

log "Done. Server status:"; systemctl --no-pager --lines=3 status picobrew-server || true
if [ "$MODE" = hotspot ]; then log "NEXT: sudo reboot - then join Wi-Fi '$AP_SSID' (password '$AP_PASS') and open http://$AP_IP/"; fi
