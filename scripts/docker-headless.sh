#!/bin/sh
# Plays a scenario (see headless-session.sh) in the container and leaves the
# screenshots and logs in out/.
# Usage: docker-headless.sh SCENARIO [compositor options]
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
scenario=$1
shift
docker run --rm -e LANG=C.UTF-8 -v "$root":/src -w /src -e SCREEN -e STARTUP_WAIT win31de-dev \
    sh scripts/headless-session.sh build-docker out "$scenario" "$@"
