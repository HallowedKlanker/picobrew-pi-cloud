#!/usr/bin/env bash
# Makes the Pi broadcast the PICOBREW Wi-Fi and answer DNS for picobrew.com with its own address.
# Uses NetworkManager (default on Raspberry Pi OS Bookworm/Trixie): "ipv4.method shared" runs a
# dnsmasq that serves DHCP + DNS on the hotspot; a drop-in adds the picobrew.com override.
# Does NOT switch the radio over until reboot, so an SSH session over Wi-Fi is not cut mid-install.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
load_env
need_root
need nmcli "Raspberry Pi OS Bookworm/Trixie use NetworkManager"

[ "${#AP_PASS}" -ge 8 ] && [ "${#AP_PASS}" -le 63 ] || die "AP_PASS must be 8-63 characters"
case "$AP_CHANNEL" in 1|6|11) ;; *) warn "AP_CHANNEL=$AP_CHANNEL (1, 6 or 11 recommended)";; esac

# regulatory country: without it the Pi's radio can stay soft-blocked / can't start an AP
if command -v raspi-config >/dev/null 2>&1; then raspi-config nonint do_wifi_country "$WIFI_COUNTRY" || warn "could not set Wi-Fi country"; fi
rfkill unblock wifi 2>/dev/null || true

# warn if Wi-Fi is the Pi's only link: the hotspot takes over wlan0
if ! nmcli -t -f DEVICE,STATE device | grep -q '^eth0:connected'; then
  warn "eth0 is not connected. After reboot wlan0 becomes the PICOBREW hotspot and the Pi will have no internet."
  warn "You can still reach it by joining PICOBREW and using: ssh <user>@${AP_IP}"
fi

mkdir -p /etc/NetworkManager/dnsmasq-shared.d
cat > /etc/NetworkManager/dnsmasq-shared.d/picobrew.conf <<EOC
# picobrew-pi-cloud: send the PicoBrew cloud name (and any subdomain) to this Pi
address=/picobrew.com/${AP_IP}
EOC

nmcli connection delete picobrew-ap >/dev/null 2>&1 || true
nmcli connection add type wifi ifname "$WIFI_IFACE" con-name picobrew-ap autoconnect yes ssid "$AP_SSID" \
  802-11-wireless.mode ap 802-11-wireless.band bg 802-11-wireless.channel "$AP_CHANNEL" \
  802-11-wireless.powersave 2 \
  wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$AP_PASS" wifi-sec.proto rsn wifi-sec.pairwise ccmp wifi-sec.group ccmp \
  ipv4.method shared ipv4.addresses "${AP_IP}/24" ipv6.method disabled \
  connection.autoconnect-priority 100 >/dev/null
log "Hotspot '$AP_SSID' configured on $WIFI_IFACE ($AP_IP). It starts after the next reboot."
