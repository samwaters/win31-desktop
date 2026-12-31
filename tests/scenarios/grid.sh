# The sizing grid: with a granularity of 4 (32 pixels) a window that is
# moved or sized lands on the grid.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
drag() { xdotool mousemove "$1" "$2" mousedown 1; sleep 0.2; xdotool mousemove "$3" "$4"; sleep 0.2; xdotool mouseup 1; sleep 0.5; }
dclick 176 202
xdotool key d Return; sleep 0.8
xdotool key alt+g ctrl+a; xdotool type 4; xdotool key Return; sleep 0.8; shot 01-grid-set
# Control Panel by its title bar, 17 across and 21 down.
drag 300 86 317 107; shot 02-moved
# Program Manager's right edge pulled 45 to the right.
drag 686 250 731 250; shot 03-sized
