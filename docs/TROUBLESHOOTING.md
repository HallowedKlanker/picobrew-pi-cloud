# Troubleshooting

Start with `./scripts/status.sh`: it checks the service, the API, the hotspot and the DNS override.

## I can't see the PICOBREW Wi-Fi
- Did you `sudo reboot` after `install.sh`? The hotspot starts on next boot.
- `nmcli connection show --active` should list **picobrew-ap**. If not: `sudo nmcli connection up picobrew-ap` and read the error.
- `rfkill list`: if Wi-Fi is "blocked", run `sudo rfkill unblock wifi` and make sure the country is set: `sudo raspi-config nonint do_wifi_country US` (use yours).
- Pre-Bookworm Raspberry Pi OS (wpa_supplicant/dhcpcd networking, no `nmcli`) won't work with the NetworkManager hotspot: use Raspberry Pi OS Bookworm or newer.
- Channel congestion: set `AP_CHANNEL=1` or `11` in `/etc/picobrew/pi.env` and rerun `sudo scripts/setup-hotspot.sh && sudo reboot`.

## The Pico won't join PICOBREW
- Pico radios are **2.4 GHz only**; the hotspot is forced to 2.4 GHz (`band bg`).
- Re-enter the password on the Pico slowly (it's case sensitive). Short passwords (8 chars) are easier with the knob.
- The hotspot is WPA2-AES (CCMP) only. If a very old Pico refuses it, open an issue; upstream's image also advertised WPA2 with TKIP for the group cipher.
- Watch it connect: `sudo journalctl -u NetworkManager -f`.

## Pico joins but nothing happens / "can't connect to server"
1. `sudo systemctl status picobrew-server` must be `active (running)`. Logs: `sudo journalctl -u picobrew-server -n 100`.
2. On a device on PICOBREW: `nslookup picobrew.com 192.168.72.1` must answer `192.168.72.1`. If not, check `/etc/NetworkManager/dnsmasq-shared.d/picobrew.conf` exists and run `sudo nmcli connection down picobrew-ap; sudo nmcli connection up picobrew-ap`.
3. `curl 'http://192.168.72.1/API/pico/checkFirmware?uid=x&version=0.1.34'` must print `#F#`.
4. Watch live requests while the Pico connects: `sudo journalctl -u picobrew-server -f`. You should see `/API/pico/...` lines. None = DNS/Wi-Fi problem; errors = server problem.

## Pico shows no recipes
- Files must be directly in `/opt/picobrew_pico/app/recipes/pico/` (not in `archive/`), and the server must be restarted after adding files by hand: `sudo systemctl restart picobrew-server`. (Upstream loads the folder at startup.)
- Check what the Pico will see: `curl 'http://192.168.72.1/API/pico/getAssociatedPaks?uid=x'`.
- Original PicoPaks are identified by RFID; with the cloud gone their recipes aren't known. Make your own recipe and use a reusable pak.

## Firmware prompts
The server only offers firmware after you set the Machine Type on `/devices` and only to machines older than 0.1.34. Pick the **right** type ("Picobrew Pro/S" vs "PicoBrew C"): the firmware files differ and the wrong one can brick the machine.

## "Address already in use" on port 80
Something else binds port 80 (apache/nginx?): `sudo ss -ltnp | grep ':80 '`. Stop it. (The Pico needs port 80.)

## Install failed
- `python3-venv` missing: `sudo apt-get install -y python3-venv`.
- pip build errors on a 32-bit Pi Zero W: the installer adds `build-essential python3-dev`; it can take 10+ minutes.
- No internet during install: the Pi needs Ethernet (or home Wi-Fi from the Imager settings) **before** the hotspot is enabled.

## Get back to normal Wi-Fi
`sudo ./uninstall.sh && sudo reboot` (your recipes/sessions are kept unless you pass `--purge`).
