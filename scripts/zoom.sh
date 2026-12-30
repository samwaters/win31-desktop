#!/bin/sh
# Enlarges part of a screenshot in out/ without smoothing, to inspect pixels.
# Usage: zoom.sh INPUT.png OUTPUT.png CROP(WxH+X+Y) [FACTOR]
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
docker run --rm -e LANG=C.UTF-8 -v "$root":/src -w /src/out win31de-dev \
    convert "$1" -crop "$3" +repage -filter point -resize "${4:-4}00%" "$2"
