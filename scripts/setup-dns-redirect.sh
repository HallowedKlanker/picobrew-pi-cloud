#!/usr/bin/env bash
# ALTERNATIVE to the hotspot: keep the Pico on your normal Wi-Fi and have the Pi answer DNS for
# picobrew.com. Only works if you can make your router hand out the Pi as its DNS server
# (the Pico has no setting for DNS). Give the Pi a fixed/reserved IP in your router first.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
load_env
need_root
PI_IP="${PI_IP:-$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}')}"
[ -n "$PI_IP" ] || die "could not detect the Pi's LAN IP; run: sudo PI_IP=192.168.x.y $0"
DEBIAN_FRONTEND=noninteractive apt-get install -y -q dnsmasq
cat > /etc/dnsmasq.d/picobrew.conf <<EOC
# picobrew-pi-cloud: answer picobrew.com with this Pi, forward everything else
address=/picobrew.com/${PI_IP}
server=1.1.1.1
server=9.9.9.9
cache-size=500
EOC
systemctl enable dnsmasq
systemctl restart dnsmasq
log "Pi ($PI_IP) now answers picobrew.com. Set your router's DHCP DNS server to $PI_IP, then test:"
log "  dig +short picobrew.com @$PI_IP     # should print $PI_IP"
