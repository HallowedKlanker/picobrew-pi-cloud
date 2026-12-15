#!/usr/bin/env bash
# Installs the picobrew_pico server at a pinned commit into $PREFIX with its own venv and config.yaml.
# Needs no root if PREFIX is writable (used by the smoke test). Safe to re-run.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
load_env
need git "sudo apt install git"
need python3 "sudo apt install python3"

mkdir -p "$PREFIX"
if [ ! -d "$PREFIX/.git" ]; then
  log "Fetching picobrew_pico @ $UPSTREAM_REF"
  git -C "$PREFIX" init -q
  git -C "$PREFIX" remote add origin "$UPSTREAM_URL"
fi
git -C "$PREFIX" remote set-url origin "$UPSTREAM_URL"
git -C "$PREFIX" fetch -q --depth 1 origin "$UPSTREAM_REF"
git -C "$PREFIX" checkout -q --detach -f FETCH_HEAD
log "Server source at $(git -C "$PREFIX" rev-parse --short HEAD)"

log "Creating Python venv and installing requirements (a few minutes on a Pi Zero)"
python3 -m venv "$PREFIX/venv" || die "python3-venv missing: sudo apt install python3-venv"
"$PREFIX/venv/bin/pip" install -q --upgrade pip
"$PREFIX/venv/bin/pip" install -q -r "$REPO_DIR/requirements-pi.txt"

if [ ! -f "$PREFIX/config.yaml" ]; then
  render "$REPO_DIR/config/config.yaml.template" > "$PREFIX/config.yaml"
  log "Wrote $PREFIX/config.yaml"
else
  log "Keeping existing $PREFIX/config.yaml"
fi
# create the data folders now so permissions are right before the service starts
mkdir -p "$PREFIX"/app/recipes/{pico,zymatic,zseries}/archive "$PREFIX"/app/sessions/{brew,ferm,iSpindel,still,tilt}/{active,archive}

if [ "$(id -u)" -eq 0 ] && id "$SERVICE_USER" >/dev/null 2>&1; then
  chown -R "$SERVICE_USER:$SERVICE_USER" "$PREFIX"
fi
log "Server installed in $PREFIX"
