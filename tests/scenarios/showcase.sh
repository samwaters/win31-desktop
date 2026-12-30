# A desktop with a Wayland program, two X11 programs and a minimized window.
xdisplay=$(ls /tmp/.X11-unix | grep -v X99 | head -1 | sed 's/^X/:/')
DISPLAY=$xdisplay xclock -geometry 150x150 >>"$out/clients.log" 2>&1 &
sleep 2; xdotool key alt+space; sleep 0.3; xdotool key n; sleep 0.5
client "$WIN31DE_BUILD/win31de-demo-client"; sleep 2
xdotool mousemove 300 106 mousedown 1; sleep 0.1; xdotool mousemove 500 300; sleep 0.1; xdotool mousemove 700 420; sleep 0.2; xdotool mouseup 1; sleep 0.4
DISPLAY=$xdisplay xterm -geometry 70x14 >>"$out/clients.log" 2>&1 &
sleep 2.5
xdotool mousemove 300 130 mousedown 1; sleep 0.1; xdotool mousemove 400 300; sleep 0.1; xdotool mousemove 560 180; sleep 0.2; xdotool mouseup 1; sleep 0.4
xdotool type 'echo Win31DE'; xdotool key Return; sleep 0.5; shot showcase
