#!/usr/bin/env bash
# Creates the public repo HallowedKlanker/picobrew-pi-cloud (if needed) and pushes main. Needs GITHUB_TOKEN (repo create + contents write).
set -euo pipefail
cd "$(dirname "$0")"
: "${GITHUB_TOKEN:?set GITHUB_TOKEN}"
OWNER=HallowedKlanker; NAME=picobrew-pi-cloud
code=$(curl -s -o /tmp/pbr.json -w '%{http_code}' -H "Authorization: Bearer $GITHUB_TOKEN" -H "Accept: application/vnd.github+json" "https://api.github.com/repos/$OWNER/$NAME")
if [ "$code" != 200 ]; then
  curl -sS -f -X POST -H "Authorization: Bearer $GITHUB_TOKEN" -H "Accept: application/vnd.github+json" https://api.github.com/user/repos \
    -d '{"name":"'"$NAME"'","description":"Raspberry Pi replacement cloud for PicoBrew Pico S/C/Pro brewers (hotspot + DNS override + systemd, built on chiefwigms/picobrew_pico)","private":false,"has_issues":true}' >/dev/null
fi
git remote remove origin 2>/dev/null || true
git remote add origin "https://x-access-token:${GITHUB_TOKEN}@github.com/$OWNER/$NAME.git"
git push -u origin main
git remote set-url origin "https://github.com/$OWNER/$NAME.git"
curl -sS -X PUT -H "Authorization: Bearer $GITHUB_TOKEN" "https://api.github.com/repos/$OWNER/$NAME/topics" -H "Accept: application/vnd.github+json" -d '{"names":["picobrew","raspberry-pi","homebrew","networkmanager","iot"]}' >/dev/null || true
echo "https://github.com/$OWNER/$NAME"
