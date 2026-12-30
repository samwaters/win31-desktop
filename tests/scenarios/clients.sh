# An application window: popups, typing, resizing by the frame.
client "$WIN31DE_BUILD/win31de-demo-client"; sleep 2
xdotool mousemove 140 104 click 1; sleep 0.6; shot 01-client-menu
xdotool key Escape; sleep 0.3
xdotool mousemove 355 198 click 1; sleep 0.6; shot 02-client-combo
xdotool key Escape; sleep 0.3
xdotool mousemove 325 171 click 1; sleep 0.3; xdotool type 'typed into the client'; sleep 0.4; shot 03-client-typing
# Resize from the bottom-right corner, then from the left edge.
xdotool mousemove 608 353 mousedown 1; sleep 0.1; xdotool mousemove 650 400; sleep 0.1; xdotool mousemove 700 450; sleep 0.3; xdotool mouseup 1; sleep 0.5; shot 04-resized-corner
xdotool mousemove 121 200 mousedown 1; sleep 0.1; xdotool mousemove 100 200; sleep 0.1; xdotool mousemove 80 200; sleep 0.3; xdotool mouseup 1; sleep 0.5; shot 05-resized-left
# Double-click the title bar to maximize, and again to restore.
xdotool mousemove 300 82 click --repeat 2 --delay 80 1; sleep 0.7; shot 06-maximized
xdotool mousemove 300 10 click --repeat 2 --delay 80 1; sleep 0.7; shot 07-restored
