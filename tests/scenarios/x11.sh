# X11 programs through XWayland: frame, typing, a pop-up menu, move, resize,
# maximize, minimize and close.
xdisplay=$(ls /tmp/.X11-unix | grep -v X99 | head -1 | sed 's/^X/:/')
echo "x11 display: $xdisplay" >>out/clients.log
DISPLAY=$xdisplay xterm -geometry 60x12 -fa Monospace -fs 9 >>out/clients.log 2>&1 &
sleep 2.5; shot 01-xterm
xdotool mousemove 300 200 click 1; sleep 0.3; xdotool type 'echo hello from X11'; xdotool key Return; sleep 0.6; shot 02-xterm-typed
DISPLAY=$xdisplay xclock -geometry 160x160 >>out/clients.log 2>&1 &
sleep 2; shot 03-xclock
DISPLAY=$xdisplay xprop -root _NET_ACTIVE_WINDOW _NET_SUPPORTING_WM_CHECK >>out/clients.log 2>&1
DISPLAY=$xdisplay xwininfo -root -tree >>out/clients.log 2>&1
