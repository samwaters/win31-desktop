# Control Panel's Cursors item, and Mouse Trails.
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
theme="$XDG_RUNTIME_DIR/win31de/icons/Win31DE/cursors"
state() {
    {
        echo "== $1"
        grep -A4 '^\[Cursors\]' "$HOME/.config/win31de/win31de.ini" 2>&1 || true
        md5sum "$theme/left_ptr" "$theme/xterm" 2>&1 || true
        echo
    } >>"$out/cursors-state.txt"
}
rm -f "$out/cursors-state.txt"
state "at start"

dclick 176 202
xdotool key u Return; sleep 1; shot 01-cursors
xdotool key Down Down; sleep 0.4; shot 02-wait-selected
xdotool key Home alt+b; sleep 0.8; shot 03-browse
xdotool type /usr/share/icons/Adwaita/cursors/default; xdotool key Return; sleep 0.8; shot 04-arrow-replaced
xdotool key alt+s Down alt+b; sleep 0.8
xdotool type /usr/share/icons/Adwaita/cursors/text; xdotool key Return; sleep 0.8; shot 05-ibeam-replaced
xdotool key alt+s Down alt+b; sleep 0.8
xdotool type /etc/hostname; xdotool key Return; sleep 0.8; shot 06-not-a-cursor
xdotool key Return; sleep 0.4
xdotool key alt+s Up; sleep 0.3; xdotool key alt+d; sleep 0.4; shot 07-ibeam-default-again
xdotool key alt+s Return; sleep 0.8
xdotool mousemove 600 500; sleep 0.5; shot 08-new-arrow
state "after replacing the arrow"

# Mouse Trails.
xdotool key m Return; sleep 0.8
xdotool key alt+t; sleep 0.3; shot 09-trails-ticked
xdotool key Return; sleep 0.6
(for step in 1 2 3 4 5 6 7 8 9 10 11 12; do xdotool mousemove $((500 + step * 14)) $((450 + step * 6)); sleep 0.012; done) &
mover=$!
sleep 0.12; shot 10-trails
wait "$mover"
sleep 0.6; shot 11-trails-gone

# The arrow put back.
xdotool key u Return; sleep 0.8; xdotool key alt+d; sleep 0.3; xdotool key alt+s Return; sleep 0.8
xdotool mousemove 600 500; sleep 0.5; shot 12-arrow-default-again
state "after Set Default"
