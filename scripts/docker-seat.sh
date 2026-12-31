#!/bin/sh
# Runs the seat input check (see seat-session.sh) in a privileged container,
# which it needs for virtual input devices. Results go to out/seat, or to the
# directory named by OUT_DIR.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
docker run --rm --privileged -e LANG=C.UTF-8 -e SEAT_DEBUG -e SEATD_LOG -v "$root":/src -w /src win31de-dev \
    sh scripts/seat-session.sh build-docker "${OUT_DIR:-out/seat}"
