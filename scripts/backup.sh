#!/usr/bin/env bash
# Backs up recipes, brew sessions and config.yaml to a dated tarball (keeps the newest 8).
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
load_env
if [ "$(id -un)" = "$SERVICE_USER" ]; then DEST="${BACKUP_DIR:-$PREFIX/backups}"; else DEST="${BACKUP_DIR:-$HOME/picobrew-backups}"; fi
mkdir -p "$DEST"
OUT="$DEST/picobrew-backup-$(date +%Y%m%d-%H%M%S).tar.gz"
tar -C "$PREFIX" -czf "$OUT" app/recipes app/sessions config.yaml
log "Wrote $OUT"
# shellcheck disable=SC2012
ls -1t "$DEST"/picobrew-backup-*.tar.gz 2>/dev/null | tail -n +9 | xargs -r rm -f --
