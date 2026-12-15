#!/usr/bin/env bash
# One-shot health check. Run on the Pi (no sudo needed).
. "$(dirname "$0")/lib.sh"
load_env
FAILED=0
ok()  { printf '  [ OK ] %s\n' "$*"; }
bad() { printf '  [FAIL] %s\n' "$*"; FAILED=1; }
echo "PicoBrew Pi cloud status"
if systemctl is-active --quiet picobrew-server; then ok "picobrew-server service running"; else bad "picobrew-server not running (sudo journalctl -u picobrew-server -n 50)"; fi
if curl -fsS -m 5 "http://127.0.0.1:${PORT}/API/pico/checkFirmware?uid=selftest&version=0.1.34" 2>/dev/null | grep -q '#F#'; then ok "API answers on port ${PORT}"; else bad "API not answering on port ${PORT}"; fi
if command -v nmcli >/dev/null 2>&1; then
  if nmcli -t -f NAME,DEVICE connection show --active | grep -q '^picobrew-ap:'; then ok "hotspot '$AP_SSID' is up"; else bad "hotspot not active (sudo nmcli connection up picobrew-ap)"; fi
fi
if command -v dig >/dev/null 2>&1; then
  if [ "$(dig +short +time=2 +tries=1 picobrew.com "@${AP_IP}" 2>/dev/null | head -1)" = "$AP_IP" ]; then ok "DNS: picobrew.com -> $AP_IP"; else bad "DNS override for picobrew.com not working on ${AP_IP}"; fi
fi
echo "  info: $(find "$PREFIX/app/sessions" -type f -name '*.json' 2>/dev/null | wc -l) brew session file(s) recorded so far"
exit $FAILED
