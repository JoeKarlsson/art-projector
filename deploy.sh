#!/bin/bash
# Zip roku/ and sideload it to the projector's developer installer.
# Usage: ./deploy.sh, with ROKU_HOST and ROKU_DEV_PASSWORD in the environment or in .env.local (gitignored).
# Plus at least one of: IMMICH_URL, for the loops Home Assistant sends from Immich, or loops.txt (gitignored),
# the loops built into the app ("name url" per line), so it plays with no Home Assistant at all.
set -euo pipefail
cd "$(dirname "$0")"
if [ -f .env.local ]; then set -a; . ./.env.local; set +a; fi
: "${ROKU_HOST:?set ROKU_HOST}" "${ROKU_DEV_PASSWORD:?set ROKU_DEV_PASSWORD}"
# server addresses stay out of git: Config.brs is generated here and gitignored
config=$(python3 -I tools/config.py "${IMMICH_URL:-}" "${LOOPS_FILE:-loops.txt}")
printf '%s\n' "$config" > roku/components/Config.brs
zip_path="$(mktemp -d)/art-projector.zip"
(cd roku && zip -qr "$zip_path" manifest source components images)
# Python, not curl: the installer closes the connection after its digest 401, and curl
# (and urllib) then send the zip on that dead connection ("Broken pipe"). So: fetch the
# challenge on one connection, send the zip with the digest answer on a fresh one.
result=$(python3 -I - "$zip_path" <<'EOF'
import hashlib, http.client, os, re, sys, uuid
host, password, zip_path = os.environ["ROKU_HOST"], os.environ["ROKU_DEV_PASSWORD"], sys.argv[1]
path = "/plugin_install"
def connect():
    return http.client.HTTPConnection(host, timeout=60)
c = connect(); c.request("POST", path, body=b""); challenge = c.getresponse().getheader("WWW-Authenticate", ""); c.close()
fields = dict(re.findall(r'(\w+)="([^"]*)"', challenge))
md5 = lambda s: hashlib.md5(s.encode()).hexdigest()
cnonce, nc = uuid.uuid4().hex[:16], "00000001"
answer = md5(f"{md5(f'rokudev:{fields['realm']}:{password}')}:{fields['nonce']}:{nc}:{cnonce}:auth:{md5(f'POST:{path}')}")
authorization = (f'Digest username="rokudev", realm="{fields['realm']}", nonce="{fields['nonce']}", uri="{path}", '
                 f'qop=auth, nc={nc}, cnonce="{cnonce}", response="{answer}"')
boundary = uuid.uuid4().hex
body = (f'--{boundary}\r\nContent-Disposition: form-data; name="mysubmit"\r\n\r\nInstall\r\n'
        f'--{boundary}\r\nContent-Disposition: form-data; name="archive"; filename="app.zip"\r\n'
        'Content-Type: application/zip\r\n\r\n').encode() + open(zip_path, "rb").read() + f"\r\n--{boundary}--\r\n".encode()
c = connect()
c.request("POST", path, body=body, headers={"Authorization": authorization, "Content-Type": f"multipart/form-data; boundary={boundary}"})
response = c.getresponse()
print(response.status, response.read().decode(errors="replace"))
EOF
)
rm -f "$zip_path"
if grep -q "Install Success" <<<"$result"; then
  echo "Installed on $ROKU_HOST"
elif grep -q "Identical to previous version" <<<"$result"; then
  echo "Unchanged; already installed on $ROKU_HOST"
else
  grep -oE "Install Failure[^<\"]*|Compilation Failed[^<\"]*" <<<"$result" || echo "$result" | head -c 500
  exit 1
fi
