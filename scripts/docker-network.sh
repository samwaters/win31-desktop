#!/bin/sh
# Runs the Network window against a real NetworkManager (see
# network-session.sh) in a privileged container. Results go to out/network,
# or to the directory named by OUT_DIR.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
docker run --rm --privileged -e LANG=C.UTF-8 -v "$root":/src -w /src win31de-dev \
    sh scripts/network-session.sh build-docker "${OUT_DIR:-out/network}"
