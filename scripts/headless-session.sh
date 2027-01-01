#!/bin/sh
# Runs the compositor under Xvfb inside the container and plays a scenario
# against it. The scenario is a shell fragment; it can call
#   shot NAME        save a screenshot as NAME.png
#   client CMD...    start a program connected to the compositor
# and drive the pointer and keyboard with xdotool. A scenario that starts
# something in the background must wait for it by its process id: a bare
# `wait` also waits for the desktop, which never ends.
#
# Usage: headless-session.sh BUILD_DIR OUTPUT_DIR SCENARIO [compositor options]
set -eu
build=$1
out=$2
scenario=$3
shift 3

mkdir -p "$out"
export XDG_RUNTIME_DIR=/tmp/win31de-runtime
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
export DISPLAY=:99

# HOME_SEED names a directory whose contents are copied into the home
# directory before the desktop starts.
if [ -n "${HOME_SEED:-}" ]; then
    cp -a "$HOME_SEED"/. "$HOME"/
fi

# With FAKE_UDISKS set, a stand-in for the disk service (tests/fake-udisks.py)
# runs on a bus of its own, and the desktop is pointed at that bus. `disks
# COMMAND` then plugs a drive in or pulls it out (see the stand-in).
if [ -n "${FAKE_UDISKS:-}" ]; then
    disk_bus=$(dbus-daemon --session --fork --print-address)
    export WIN31DE_UDISKS_BUS="$disk_bus"
    mkfifo /tmp/win31de-disks
    DBUS_SESSION_BUS_ADDRESS="$disk_bus" python3 "$(dirname "$0")/../tests/fake-udisks.py" \
        /tmp/win31de-media /tmp/win31de-disks >"$out/disks.log" 2>&1 &
    sleep 1
fi
disks() { echo "$1" >/tmp/win31de-disks; }

# With SESSION_BUS set, the desktop and the programs it starts share a
# session bus, as they do after a real login. The Keychain's password stores
# live on it.
if [ -n "${SESSION_BUS:-}" ]; then
    DBUS_SESSION_BUS_ADDRESS=$(dbus-daemon --session --fork --print-address)
    export DBUS_SESSION_BUS_ADDRESS
    export XDG_CURRENT_DESKTOP=Win31DE
fi

# XVFB_OPTIONS can add, for example, "-dpi 192" to imitate a dense screen.
Xvfb :99 -screen 0 "${SCREEN:-1024x768}x24" -nolisten tcp ${XVFB_OPTIONS:-} >/dev/null 2>&1 &
xvfb=$!
sleep 1
# A scenario that restarts the desktop gives it the same options again.
WIN31DE_OPTIONS="$*"
QT_QPA_PLATFORM=xcb "$build/win31de-compositor" --size "${SCREEN:-1024x768}" "$@" >"$out/compositor.log" 2>&1 &
compositor=$!
trap 'kill $compositor $xvfb 2>/dev/null || true' EXIT
sleep "${STARTUP_WAIT:-3}"

shot() {
    # A second try covers shared folders that briefly refuse to create a
    # file whose name was deleted from the other side.
    import -window root "$out/$1.png" 2>/dev/null || import -window root "$out/$1.png"
}
# With POINTER_SCALE set, pointer positions in a scenario are multiplied by
# it, so a scenario written for the plain desktop also runs magnified
# (for example SCREEN=2048x1536 POINTER_SCALE=2 with --scale 2).
xdotool() {
    remaining=$#
    scaled=0
    while [ "$remaining" -gt 0 ]; do
        argument=$1
        shift
        remaining=$((remaining - 1))
        if [ "$scaled" -gt 0 ]; then
            argument=$((argument * ${POINTER_SCALE:-1}))
            scaled=$((scaled - 1))
        elif [ "$argument" = mousemove ]; then
            scaled=2
        fi
        set -- "$@" "$argument"
    done
    command xdotool "$@"
}
client() {
    env -u DISPLAY WAYLAND_DISPLAY=win31de-0 QT_QPA_PLATFORM=wayland "$@" >>"$out/clients.log" 2>&1 &
}

export WIN31DE_BUILD="$build"
. "$scenario"
