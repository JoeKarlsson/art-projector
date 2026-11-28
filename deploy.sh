#!/bin/bash
# Zip roku/ and sideload it to the projector's developer installer.
# Usage: ROKU_HOST=<ip> ROKU_DEV_PASSWORD=<pw> ./deploy.sh
set -euo pipefail
: "${ROKU_HOST:?set ROKU_HOST}" "${ROKU_DEV_PASSWORD:?set ROKU_DEV_PASSWORD}"
cd "$(dirname "$0")"
zip_path="$(mktemp -d)/art-projector.zip"
(cd roku && zip -qr "$zip_path" manifest source components images)
result=$(curl -sS --fail --max-time 60 --digest -u "rokudev:$ROKU_DEV_PASSWORD" \
  -F mysubmit=Install -F "archive=@$zip_path" "http://$ROKU_HOST/plugin_install")
rm -f "$zip_path"
if grep -q "Install Success" <<<"$result"; then
  echo "Installed on $ROKU_HOST"
elif grep -q "Identical to previous version" <<<"$result"; then
  echo "Unchanged; already installed on $ROKU_HOST"
else
  grep -oE "Install Failure[^<\"]*|Compilation Failed[^<\"]*" <<<"$result" || echo "$result" | head -c 500
  exit 1
fi
