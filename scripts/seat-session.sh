#!/bin/sh
# Checks that the desktop gets its keyboard and mouse through the login seat.
# Runs as root inside a privileged container: it makes virtual input devices,
# starts udev and seatd, and runs the desktop as an ordinary user who is not
# allowed to open those devices. Screenshots and logs go to OUTPUT_DIR.
#
# Usage: seat-session.sh BUILD_DIR OUTPUT_DIR
set -eu
build=$1
out=$2
mkdir -p "$out"
W=1024
H=768

# New device nodes only appear in the kernel's own /dev.
mkdir -p /tmp/kernel-dev
mount -t devtmpfs none /tmp/kernel-dev
mount --bind /tmp/kernel-dev/input /dev/input

/lib/systemd/systemd-udevd --daemon
udevadm trigger --subsystem-match=input
udevadm settle

pipe=/tmp/seat-test-input
mkfifo "$pipe"
python3 tests/seat/devices.py "$pipe" >"$out/devices.log" 2>&1 &
devices=$!
input() { echo "$*" >"$pipe"; sleep "${PAUSE:-0.4}"; }
sleep 2
udevadm settle
cat "$out/devices.log"

id tester >/dev/null 2>&1 || useradd -m tester
echo "tester is in: $(id -nG tester)" | tee "$out/result.txt"
keyboard=$(sed -n 's/^devices: \([^ ]*\).*/\1/p' "$out/devices.log")
ls -l "$keyboard" | tee -a "$out/result.txt"
if runuser -u tester -- sh -c "exec 3<'$keyboard'" 2>/dev/null; then
    echo "FAIL: tester can open $keyboard directly" | tee -a "$out/result.txt"
else
    echo "ok: tester cannot open $keyboard directly" | tee -a "$out/result.txt"
fi

gcc -O1 -o /tmp/other-session tests/seat/other-session.c -lseat

SEATD_VTBOUND=0 seatd -u tester -l "${SEATD_LOG:-info}" >"$out/seatd.log" 2>&1 &
seatd=$!

export DISPLAY=:99
Xvfb :99 -screen 0 "${W}x${H}x24" -nolisten tcp -ac >/dev/null 2>&1 &
xvfb=$!
sleep 1

runtime=/tmp/win31de-runtime
mkdir -p "$runtime"
chown tester "$runtime"
chmod 700 "$runtime"
: >"$out/compositor.log"
chmod 666 "$out/compositor.log"
runuser -u tester -- env XDG_RUNTIME_DIR="$runtime" DISPLAY=:99 QT_QPA_PLATFORM=xcb LANG=C.UTF-8 \
    WIN31DE_SEAT_INPUT=1 LIBSEAT_BACKEND=seatd ${SEAT_DEBUG:+WIN31DE_SEAT_DEBUG=1} \
    "$build/win31de-compositor" --size "${W}x${H}" --no-xwayland >>"$out/compositor.log" 2>&1 &
compositor=$!
trap 'echo quit >"$pipe" 2>/dev/null; kill $compositor $xvfb $seatd $devices 2>/dev/null || true' EXIT
sleep 4
# On a real screen the desktop's window always has the keyboard. Under Xvfb
# there is no window manager to give it, so it is given here.
xdotool search --onlyvisible --name . | while read -r window; do xdotool windowfocus "$window" 2>/dev/null || true; done
sleep 0.5

shot() { import -window root "$out/$1.png" 2>/dev/null || import -window root "$out/$1.png"; }
at() { input at "$1" "$2" $W $H; }

. tests/seat/scenario.sh
