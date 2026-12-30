#!/bin/sh
# Tiles screenshots from out/ into one image for review.
# Usage: contact-sheet.sh OUTPUT.png CROP(WxH+X+Y) COLUMNS FILE...
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
output=$1; crop=$2; columns=$3
shift 3
docker run --rm -e LANG=C.UTF-8 -v "$root":/src -w /src/out win31de-dev \
    montage "$@" -crop "$crop" +repage -tile "${columns}x" -geometry +4+4 -background '#404040' "$output"
