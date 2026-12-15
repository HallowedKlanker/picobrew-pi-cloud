#!/usr/bin/env bash
# Installs the pinned upstream server into a temp dir, starts it on a high port and runs the Pico emulator
# against it. Needs git, python3 (+venv) and internet. No root, no hotspot, nothing touched outside .test-run/.
set -euo pipefail
cd "$(dirname "$0")/.."
T="$PWD/.test-run"; rm -rf "$T"; mkdir -p "$T"
SERVICE_USER="$(id -un)"; export PREFIX="$T/server" PORT=18080 SERVICE_USER
scripts/install-server.sh
BASE="$PREFIX/app/static/support/base_recipes/pico/Base_Recipe_-_Saison.json"
cp "$BASE" "$PREFIX/app/recipes/pico/"
(cd "$PREFIX" && exec ./venv/bin/python server.py 127.0.0.1 "$PORT") > "$T/server.log" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null || true' EXIT
for _ in $(seq 1 30); do curl -fs "http://127.0.0.1:$PORT/" >/dev/null 2>&1 && break; sleep 1; done
RECIPE_FILE="$BASE" python3 tests/emulate_pico.py "http://127.0.0.1:$PORT" || { tail -30 "$T/server.log"; exit 1; }
