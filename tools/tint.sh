#!/bin/bash
# Makes the color copies the app's Color option plays: <name>~<color>.mp4 next to the loop.
# Each copy goes gray, then maps black -> black, a dark-mid gray -> the color, white -> a light tint of it,
# so the black stays black. Audio, if any, is copied as is.
#   tools/tint.sh loops/fluid.mp4            # all six colors
#   tools/tint.sh loops/fluid.mp4 pink blue  # just these
set -euo pipefail
src=$1; shift
[ -f "$src" ] || { echo "no such loop: $src" >&2; exit 1; }
hex_of() {
  case $1 in
    pink) echo ff4fd8 ;; violet) echo c524ff ;; blue) echo 4a7bff ;;
    cyan) echo 00dcff ;; red) echo ff1e2e ;; amber) echo ffaa28 ;;
    *) echo "unknown color $1 (pink violet blue cyan red amber)" >&2; return 1 ;;
  esac
}
colors=("$@"); [ ${#colors[@]} -gt 0 ] || colors=(pink violet blue cyan red amber)
base="${src%.mp4}"
for color in "${colors[@]}"; do
  h=$(hex_of "$color")
  curve() {  # channel value 0-255 -> "0/0 0.45/<c> 1/<c lifted 60% toward white>"
    awk -v c="$((16#$1))" 'BEGIN { c /= 255; printf "0/0 0.38/%.3f 1/%.3f", c, c + (1 - c) * 0.6 }'
  }
  out="$base~$color.mp4"
  ffmpeg -nostdin -loglevel error -y -i "$src" -map 0:v -map 0:a? -c:a copy \
    -vf "hue=s=0,curves=r='$(curve ${h:0:2})':g='$(curve ${h:2:2})':b='$(curve ${h:4:2})',format=yuv420p" \
    -c:v h264_videotoolbox -b:v 3500k -maxrate 4500k -bufsize 7000k -tag:v avc1 -movflags +faststart "$out"
  echo "ok $out"
done
