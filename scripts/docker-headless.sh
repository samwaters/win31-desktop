#!/bin/sh
# Plays a scenario (see headless-session.sh) in the container and leaves the
# screenshots and logs in out/, or in the directory named by OUT_DIR.
# Usage: docker-headless.sh SCENARIO [compositor options]
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
scenario=$1
shift
docker run --rm -e LANG=C.UTF-8 -v "$root":/src -w /src -e SCREEN -e STARTUP_WAIT -e POINTER_SCALE -e XVFB_OPTIONS -e WIN31DE_NMCLI -e FAKE_NM_MODE -e WIN31DE_TIMEDATECTL -e FAKE_TIMEDATECTL_MODE -e HOME_SEED -e FAKE_UDISKS -e SESSION_BUS -e KEYCHAIN_STORE -e WIN31DE_X11_AXIS -e FIREFOX_DEBUG -e FIREFOX_LOG -e FIREFOX_TITLEBAR -e FIREFOX_WAIT win31de-dev \
    sh scripts/headless-session.sh build-docker "${OUT_DIR:-out}" "$scenario" "$@"
