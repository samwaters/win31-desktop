# The desktop started with TrueType fonts turned off (run with HOME_SEED
# naming a home directory that holds the rule): its own text must still be
# drawn, and Fonts must offer to add fonts as none are installed.
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
fc-list >"$out/fc-list.txt" 2>&1 || true
shot 01-desktop
dclick 176 202
xdotool key f Return; sleep 1; shot 02-no-fonts
xdotool key Return; sleep 1; shot 03-add-fonts
