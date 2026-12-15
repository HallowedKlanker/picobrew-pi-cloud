#!/usr/bin/env bash
# Removes the service, hotspot and DNS override. Keeps $PREFIX/app (recipes + sessions) unless --purge.
set -euo pipefail
. "$(dirname "$0")/scripts/lib.sh"
need_root
load_env
systemctl disable --now picobrew-server picobrew-backup.timer picobrew-recipe-site 2>/dev/null || true
rm -f /etc/systemd/system/picobrew-server.service /etc/systemd/system/picobrew-backup.service /etc/systemd/system/picobrew-backup.timer /etc/systemd/system/picobrew-recipe-site.service /etc/NetworkManager/dnsmasq-shared.d/picobrew.conf /etc/dnsmasq.d/picobrew.conf
systemctl daemon-reload
if command -v nmcli >/dev/null; then nmcli connection delete picobrew-ap 2>/dev/null || true; fi
if [ "${1:-}" = "--purge" ]; then rm -rf "$PREFIX" /opt/picobrew-pi-cloud /opt/picobrew_offline; else rm -rf "$PREFIX/venv"; warn "kept $PREFIX/app (recipes/sessions); use --purge to delete"; fi
log "Removed. Reboot to restore normal Wi-Fi."
