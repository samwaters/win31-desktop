# Browse for an installed application; move a window from the keyboard;
# the desktop icon of a minimized window; the desktop's double-click.
xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.4; xdotool key alt+b; sleep 0.6
xdotool key alt+t; sleep 0.2; xdotool key Down; sleep 0.5
xdotool mousemove 312 274 click --repeat 2 --delay 80 1; sleep 0.5; shot 01-run-filled
xdotool key Escape; sleep 0.3
xdotool key alt+space; sleep 0.3; xdotool key m; sleep 0.2
xdotool key Right Right Right Right Right Down Down Down; xdotool key Return; sleep 0.4; shot 02-moved-by-keyboard
xdotool key alt+space; sleep 0.3; xdotool key n; sleep 0.5
xdotool mousemove 262 715 click 1; sleep 0.5; shot 03-icon-menu
xdotool key Escape; sleep 0.3
xdotool mousemove 262 715 click --repeat 2 --delay 80 1; sleep 0.5; shot 04-icon-restored
xdotool mousemove 900 600 click --repeat 2 --delay 80 1; sleep 0.5; shot 05-desktop-double-click
xdotool key Escape; sleep 0.3
client "$WIN31DE_BUILD/win31de-demo-client"; sleep 2
xdotool mousemove 300 82 click --repeat 2 --delay 80 1; sleep 0.7; shot 06-client-maximized
xdotool mousemove 300 10 click --repeat 2 --delay 80 1; sleep 0.7; shot 07-client-restored
