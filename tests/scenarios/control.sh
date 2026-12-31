# Control Panel: the window, its menu and status line, and the Mouse,
# Keyboard and Date/Time items.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
dclick 176 202; shot 01-control-panel
xdotool key Right Right; sleep 0.3; shot 02-arrow-keys
xdotool key alt+s; sleep 0.4; shot 03-settings-menu
xdotool key Escape Escape; sleep 0.3
xdotool key m Return; sleep 0.6; shot 04-mouse
xdotool key Escape; sleep 0.3
xdotool key k Return; sleep 0.6; shot 05-keyboard
xdotool key Escape; sleep 0.3
xdotool key t Return; sleep 0.6; shot 06-date-time
xdotool key Escape; sleep 0.3
