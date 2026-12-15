#!/usr/bin/env bash
# Move the server to another upstream commit/tag/branch:  sudo ./update.sh [REF]   (default: pinned ref)
set -euo pipefail
. "$(dirname "$0")/scripts/lib.sh"
need_root
if [ -n "${1:-}" ]; then export UPSTREAM_REF="$1"; fi
"$REPO_DIR/scripts/backup.sh" || true
"$REPO_DIR/scripts/install-server.sh"
systemctl restart picobrew-server
