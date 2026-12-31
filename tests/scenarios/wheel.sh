# Mouse wheel: over an application (Wayland and X11), and over the desktop's
# own scrolling areas.
seq 1 400 | sed 's/^/Line number /' > /tmp/wheel-lines.txt
client zenity --text-info --filename=/tmp/wheel-lines.txt --width=420 --height=300
sleep 3
shot 01-wayland-client
xdotool mousemove 330 250
sleep 0.3
xdotool click 5 click 5 click 5
sleep 0.5
shot 02-wayland-scrolled-down
xdotool click 4
sleep 0.5
shot 03-wayland-scrolled-up-one

DISPLAY=:0 xterm -geometry 60x12 -e sh -c 'seq 1 200; sleep 60' >>"$out/clients.log" 2>&1 &
sleep 3
shot 04-x11-client
xdotool mousemove 300 200
sleep 0.3
xdotool click 4 click 4 click 4
sleep 0.5
shot 05-x11-scrolled-back
