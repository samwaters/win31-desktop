# Control Panel: using the Mouse, Keyboard and Date/Time items. Run with
# WIN31DE_TIMEDATECTL=/src/tests/fake-timedatectl so the clock is left alone.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
state() {
    {
        echo "== $1"
        grep -E '^(DoubleClickSpeed|KeyboardSpeed|KeyboardDelay|MouseTrails)=' "$HOME/.config/win31de/win31de.ini" 2>&1 || true
        cat /tmp/timedatectl.log 2>&1 || true
        date '+now %Y-%m-%d %H:%M:%S'
        echo
    } >>"$out/control2-state.txt"
}
rm -f "$out/control2-state.txt" /tmp/timedatectl.log
dclick 176 202

# Mouse: a faster double click, tried on the TEST pad; the button picture.
xdotool key m Return; sleep 0.6
xdotool key alt+d Right Right Right; sleep 0.3; shot 01-double-click-faster
dclick 422 354 0.4; shot 02-test-pad
xdotool mousemove 562 300 mousedown 1; sleep 0.3; shot 03-left-button-held; xdotool mouseup 1
click 647 230 0.6
state "after Mouse"

# Keyboard: the longest delay and a slow repeat, tried in the Test field.
xdotool key k Return; sleep 0.6
xdotool key alt+d Home alt+r Home; sleep 0.3
xdotool key alt+t; xdotool keydown a; sleep 1.6; xdotool keyup a; sleep 0.2; shot 04-slow-repeat
xdotool key alt+r End alt+d End; sleep 0.3
xdotool key alt+t; xdotool keydown b; sleep 1.6; xdotool keyup b; sleep 0.2; shot 05-fast-repeat
xdotool key Return; sleep 0.6
state "after Keyboard"

# Date/Time: the month stepped on, the day typed, the hour stepped twice.
xdotool key t Return; sleep 0.6
click 525 266; shot 06-month-stepped
xdotool key Tab; xdotool type 15; sleep 0.3
click 412 323; click 525 318; click 525 318; shot 07-hour-stepped
xdotool key Return; sleep 1; shot 08-after-ok
state "after Date/Time"
