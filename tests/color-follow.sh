#!/bin/bash
# On-device test of the Color option's Follow lights: sends fake light colors over ECP (the room lights
# are never touched) and checks which color copy the app plays, from its debug log.
# Needs: the app open on a tinted loop (e.g. moon-jellies) with Color = Follow lights.
#   ROKU_HOST=<roku ip> tests/color-follow.sh
set -euo pipefail
host=${ROKU_HOST:?set ROKU_HOST}
log=$(mktemp); trap 'rm -f "$log"' EXIT
last_color() {  # the debug log flushes lazily, so read it over two short connections
  for _ in 1 2; do nc "$host" 8085 >> "$log" 2>/dev/null & sleep 3; kill $! 2>/dev/null || true; done
  grep -a "art-projector: playing" "$log" | tail -1 | sed -n 's/.*color=\([a-z]*\).*/\1/p'
}
fail=0
for case in "FF1E2E red" "BD44FF violet" "FF4FD8 pink" "4A7BFF blue" "00DCFF cyan" "FFAA28 amber" "FFC96A amber" "F0F0F0 " "000000 "; do
  set -- $case; light=$1; want=${2:-}
  curl -s -X POST "http://$host:8060/input?light=$light" -o /dev/null
  sleep 4
  got=$(last_color)
  if [ "$got" = "$want" ]; then echo "ok   light=$light -> '${got}'"; else echo "FAIL light=$light -> '${got}', want '${want}'"; fail=1; fi
done
exit $fail
