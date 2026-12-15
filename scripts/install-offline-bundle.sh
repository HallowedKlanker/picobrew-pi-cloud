#!/usr/bin/env bash
# Installs an unzipped "picobrew_offline" recipe bundle (offline copy of the public recipe library, 343
# converted Pico recipes and a pico_library.py helper) next to the server and serves the browsable recipe
# site on port OFFLINE_SITE_PORT. Usage: sudo scripts/install-offline-bundle.sh /path/to/picobrew_offline
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
load_env
need_root
SRC="${1:-}"
{ [ -d "$SRC/library" ] && [ -f "$SRC/tools/pico_library.py" ]; } || die "usage: $0 /path/to/picobrew_offline (folder containing library/ and tools/)"
OFFLINE_DIR=${OFFLINE_DIR:-/opt/picobrew_offline}
rm -rf "$OFFLINE_DIR"; cp -r "$SRC" "$OFFLINE_DIR"; chown -R "$SERVICE_USER:$SERVICE_USER" "$OFFLINE_DIR"
cat > /usr/local/bin/pico-library <<EOC
#!/bin/sh
# wrapper: library helper pointed at this server's recipe folder
PICO_RECIPES_DIR="$PREFIX/app/recipes/pico" exec python3 $OFFLINE_DIR/tools/pico_library.py "\$@"
EOC
chmod 755 /usr/local/bin/pico-library
if [ -d "$OFFLINE_DIR/site" ]; then
  export OFFLINE_DIR
  render "$REPO_DIR/config/picobrew-recipe-site.service" > /etc/systemd/system/picobrew-recipe-site.service
  systemctl daemon-reload; systemctl enable --now picobrew-recipe-site
  log "Recipe website: http://${AP_IP}:${OFFLINE_SITE_PORT}/"
fi
log "Add ONE recipe to the Pico's menu:  sudo -u $SERVICE_USER pico-library activate \"An Hour and 30\" && sudo systemctl restart picobrew-server"
log "The server reads the recipe folder at startup, so restart it after changing recipes. Keep the Pico menu short (under ~20 recipes): the server sends every file in app/recipes/pico/ to the machine."
