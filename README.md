# picobrew-pi-cloud

A Raspberry Pi that **replaces the shut-down PicoBrew cloud** so a Pico S / C / Pro keeps working: the Pi broadcasts its own Wi-Fi, answers `picobrew.com` with itself, serves recipes to the machine and logs brew sessions with live graphs.

[![CI](https://github.com/HallowedKlanker/picobrew-pi-cloud/actions/workflows/ci.yml/badge.svg)](https://github.com/HallowedKlanker/picobrew-pi-cloud/actions/workflows/ci.yml)

- **Targets:** PicoBrew **Pico S, Pico C, Pico Pro** (the server also handles Zymatic; Z series needs HTTPS and is *not* set up here).
- **You do not flash or modify the Pico.** It just joins the Pi's Wi-Fi and "phones home" to the Pi.
- **Server:** [chiefwigms/picobrew_pico](https://github.com/chiefwigms/picobrew_pico) (MIT), fetched at a pinned commit. This repo adds a one-command installer for **current Raspberry Pi OS (Bookworm / Trixie)**, a NetworkManager hotspot + DNS override, a systemd service, backups, a health check and an automated test that emulates a Pico.

Why not just use upstream's 2021 image? It is Buster-based, 660 MB, probably doesn't boot on a Pi 5 / Zero 2 W, and upstream's pinned `eventlet 0.36.1` crashes on Python 3.13 (Pi OS Trixie) with `module 'eventlet.green.thread' has no attribute 'start_joinable_thread'`. This repo uses a fresh OS and a fixed dependency set (`requirements-pi.txt`). The upstream image still works if you'd rather use it: see [its releases](https://github.com/chiefwigms/picobrew_pico/releases).

## How it works

```
 Pico  --Wi-Fi "PICOBREW"-->  Raspberry Pi (192.168.72.1)
                                 |- NetworkManager hotspot + DHCP + DNS:  picobrew.com -> 192.168.72.1
                                 '- picobrew_pico server on port 80 (systemd: picobrew-server)
 phone/laptop on same Wi-Fi  --> http://192.168.72.1/   (recipes, sessions, devices)
```

The Pico has no DNS setting, so the Pi *is* the Wi-Fi it joins. That is why this works with any home router, including Starlink's.

## Parts list

| Part | Notes | Link |
|---|---|---|
| Raspberry Pi: **Pi 4 Model B (2 GB)** *(recommended)*, Pi 3 B+, Pi 5, or Zero 2 W | If you already own a Pi, any of these works. Pi 4/3B+/5 have Ethernet, so you keep internet + SSH on your home LAN while wlan0 is the Pico hotspot. A Zero 2 W has one radio and no Ethernet: it works, but you manage it by joining the PICOBREW Wi-Fi. | [Pi 4 B](https://www.raspberrypi.com/products/raspberry-pi-4-model-b/) · [Pi 3 B+](https://www.raspberrypi.com/products/raspberry-pi-3-model-b-plus/) · [Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/) · [Zero 2 W](https://www.raspberrypi.com/products/raspberry-pi-zero-2-w/) |
| Official power supply | 5 V/3 A USB-C (Pi 4), 5 V/5 A (Pi 5), micro-USB 2.5 A (Zero 2 W / 3B+). Under-voltage causes Wi-Fi dropouts mid-brew. | [USB-C PSU](https://www.raspberrypi.com/products/type-c-power-supply/) |
| microSD card, 16 GB or larger, A1/A2 | Use a good brand; a brew log writes to it every few seconds. | [Raspberry Pi SD cards](https://www.raspberrypi.com/products/sd-cards/) |
| Ethernet cable (Pi 3B+/4/5) | Optional but recommended: lets you SSH in and keeps the Pi online while wlan0 is the hotspot. | any Cat5e/6 patch cable |
| microSD card reader | If your computer has no slot. | any USB reader |

Software on your computer: [Raspberry Pi Imager](https://www.raspberrypi.com/software/). *(raspberrypi.com returns 403 to scripted link checks; these are the official product pages.)*

## Step by step

### 1. Flash the card (on your computer)
1. Open **Raspberry Pi Imager** -> choose your Pi -> OS: **Raspberry Pi OS Lite (64-bit)** (Pi Zero W v1: 32-bit) -> pick the microSD.
2. Click **Edit Settings** (OS customisation): set hostname `picobrew`, a **username and password**, your **home Wi-Fi** *only if you won't use Ethernet*, your **Wi-Fi country**, and enable **SSH** (password auth). Write the card.
3. Put the card in the Pi. Plug in Ethernet (if you have it), then power.

### 2. Install (over SSH, ~5-10 minutes)
```bash
ssh <your-username>@picobrew.local          # or the Pi's IP from your router's device list
sudo apt-get update && sudo apt-get install -y git
git clone https://github.com/HallowedKlanker/picobrew-pi-cloud.git
cd picobrew-pi-cloud
sudo ./install.sh                           # server + hotspot
sudo reboot
```
Defaults: Wi-Fi name **PICOBREW**, password **PICOBREW**, Pi address **192.168.72.1**. To change them, *before* running the installer create `/etc/picobrew/pi.env` with e.g. `AP_PASS=mybrewpass1` (see [config/pi.env.example](config/pi.env.example)). Anyone in range who knows that password can use the Pi's web page (it has no login), so change it if your neighbors are curious.

> **Wi-Fi-only Pi warning:** after the reboot wlan0 becomes the PICOBREW hotspot, so a Pi without Ethernet is no longer on your home network and has no internet. Reach it by joining PICOBREW and running `ssh <user>@192.168.72.1`.

### 3. Check it (after the reboot, ~2 minutes)
```bash
./scripts/status.sh      # run from the repo folder (or /opt/picobrew-pi-cloud/scripts/status.sh)
```
All lines should say OK. Then from your phone: join the **PICOBREW** Wi-Fi and open <http://192.168.72.1/>.

### 4. Connect the Pico (at the machine)
1. Power on the Pico (the Pi should already be running).
2. On the Pico: Wi-Fi/network setup -> select **PICOBREW** with the control knob -> enter the password (**PICOBREW** by default) -> OK. (Pico Pro manual: *"Connect to your home WiFi network by selecting it with the Control Knob, then enter your WiFi password."*)
3. On your phone/laptop (on PICOBREW) open **http://192.168.72.1/devices**. The Pico appears with its 32-character **Product ID** after it connects. Set its **Machine Type**: **"Picobrew Pro/S"** for Pico S and Pico Pro, **"PicoBrew C"** for Pico C. Give it a name.

### 5. Get a recipe onto the Pico
The Pico's menu shows every recipe file in `app/recipes/pico/` on the Pi.
- Web UI: **http://192.168.72.1/pico_recipes** -> create a recipe or **Upload Recipe** (upstream's *Base Recipes* under Support -> Pico C are good starting points).
- The server reads the recipe folder **at startup** (verified in the test): if you copy files in by hand, run `sudo systemctl restart picobrew-server`.
- **Don't edit rows 1-3** (Preparing to Brew / Heating / Dough In) and keep drain times 0 except Mash Out (2) and the last hop (5), or you can damage the Pico (upstream rule).
- Original PicoPak RFID recipes are gone with the cloud; add your own recipe and brew with your own grains/hops in a reusable pak ([PakHacking guide](https://thirstybastards.com/pakhacking-customizing-picobrew-packs/)).

**Optional: 1,320 recipes offline.** There's a community mirror of PicoBrew's recipe site ([Justin-Credible/picobrew-recipes](https://github.com/Justin-Credible/picobrew-recipes), [browse it](https://justin-credible.github.io/picobrew-recipes/)). If you have the unzipped `picobrew_offline` bundle (343 recipes already converted to server format, with a `pico_library.py` helper), copy it to the Pi and run:
```bash
sudo scripts/install-offline-bundle.sh /path/to/picobrew_offline
pico-library search ipa --origin official --converted
sudo -u picobrew pico-library activate "An Hour and 30" && sudo systemctl restart picobrew-server
```
Keep the active menu under ~20 recipes (the server sends every file in the folder to the machine).

### Alternative: no hotspot (DNS redirect)
If you can set your router's DHCP **DNS server** to the Pi, you can keep the Pico on your normal Wi-Fi: `sudo ./install.sh --dns-only` makes the Pi answer `picobrew.com` and forward everything else. Many consumer routers don't expose a DNS setting (I haven't verified Starlink's stock router either way), which is why the hotspot is the default. *Untested.*

## Day-to-day
| What | Command |
|---|---|
| Health check | `./scripts/status.sh` |
| Server logs | `sudo journalctl -u picobrew-server -f` |
| Restart | `sudo systemctl restart picobrew-server` |
| Backup now (also weekly via timer) | `sudo -u picobrew /opt/picobrew-pi-cloud/scripts/backup.sh` -> `/opt/picobrew_pico/backups/` |
| Change upstream version | `sudo ./update.sh <commit-or-tag>` |
| Remove | `sudo ./uninstall.sh` (add `--purge` to delete recipes/sessions too) |

Data lives in `/opt/picobrew_pico/app/recipes` and `/opt/picobrew_pico/app/sessions`; config in `/opt/picobrew_pico/config.yaml`.

## What is tested

| | Status |
|---|---|
| Server installs at the pinned commit into a fresh venv on Python 3.13 and starts | ✅ tested (`tests/smoke_test.sh`, also in CI) |
| Pico API as the machine calls it: register, firmware check/download, session, recipe list, recipe fetch, brew log; web UI pages; device typing | ✅ tested with `tests/emulate_pico.py` (12 checks) |
| Shell scripts pass `shellcheck`; systemd units render from templates | ✅ |
| `install.sh` on real Raspberry Pi OS (apt, useradd, systemd enable) | ⚠️ **not yet run on a Pi** |
| NetworkManager hotspot + `picobrew.com` DNS override | ⚠️ **not yet run on a Pi** (commands follow NetworkManager's documented `ipv4.method shared` + `dnsmasq-shared.d`) |
| A real Pico S/C/Pro joining the hotspot and brewing | ⚠️ **not yet tested** |
| DNS-redirect mode, offline-bundle installer, backup timer | ⚠️ not tested on a Pi (backup script and the recipe helper were run on a dev box) |

If something fails, open an issue with `sudo journalctl -u picobrew-server -n 100` and `nmcli connection show picobrew-ap` output.

## Troubleshooting
See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Credits & licenses
- **[chiefwigms/picobrew_pico](https://github.com/chiefwigms/picobrew_pico)** (MIT, © 2020 Pete) and its contributors, who reverse-engineered the PicoBrew API and wrote the server. It builds on [@hotzenklotz/picobrew-server](https://github.com/hotzenklotz/picobrew-server), Brian Moineau (PicoFerm API) and [@tmack8001](https://github.com/tmack8001) (Z series support, releases). The hotspot defaults come from their Pi image recipe.
- [Justin-Credible/picobrew-recipes](https://github.com/Justin-Credible/picobrew-recipes): archive of PicoBrew's public recipe site.
- [PakHacking: customizing PicoBrew paks](https://thirstybastards.com/pakhacking-customizing-picobrew-packs/).
- PicoBrew is a trademark of its owners; this project is unaffiliated.
- This repo is MIT licensed ([LICENSE](LICENSE), [NOTICE](NOTICE)). The upstream server is downloaded at install time, not redistributed here.
