#!/usr/bin/env bash
# shellcheck shell=bash
# Shared helpers. Source this; it loads config (user files win over defaults).
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

log()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mWARN:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "missing command: $1 ($2)"; }
need_root() { [ "$(id -u)" -eq 0 ] || die "run this with sudo"; }

load_env() {
  local f
  # user overrides first (plain assignments), then the defaults file fills in whatever is still unset
  for f in /etc/picobrew/pi.env "$REPO_DIR/config/pi.env" "${PICO_ENV:-}"; do
    # shellcheck disable=SC1090
    if [ -n "$f" ] && [ -f "$f" ]; then . "$f"; fi
  done
  # shellcheck disable=SC1091
  . "$REPO_DIR/config/pi.env.example"
}

# render FILE: replaces @VAR@ tokens with the values of the matching shell variables
render() {
  sed -e "s|@AP_IP@|${AP_IP}|g" -e "s|@PREFIX@|${PREFIX}|g" -e "s|@SERVICE_USER@|${SERVICE_USER}|g" \
      -e "s|@PORT@|${PORT}|g" -e "s|@OFFLINE_DIR@|${OFFLINE_DIR:-/opt/picobrew_offline}|g" \
      -e "s|@OFFLINE_SITE_PORT@|${OFFLINE_SITE_PORT}|g" -e "s|@REPO_INSTALL_DIR@|${REPO_INSTALL_DIR:-$REPO_DIR}|g" "$1"
}
