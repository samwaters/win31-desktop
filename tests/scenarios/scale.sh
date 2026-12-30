# The desktop magnified: run with SCREEN=2048x1536 and --scale 2.
# Programs are started from the Run dialog so they get the desktop's
# environment, including its pointer theme.
run() {
    xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.5
    xdotool type "$1"; xdotool key Return
}
xdotool mousemove 300 260; sleep 0.3
shot 01-scaled
xdotool mousemove 160 136 click 1; sleep 0.5
xdotool mousemove 250 300; sleep 0.3; shot 02-scaled-menu
xdotool key Escape; sleep 0.3
run "/src/$WIN31DE_BUILD/win31de-demo-client"; sleep 0.4; shot 03-scaled-busy
sleep 2
xdotool mousemove 700 380; sleep 0.3; shot 04-scaled-client
xdotool mousemove 500 330; sleep 0.3; shot 05-scaled-client-ibeam
xdotool mousemove 320 210 click 1; sleep 0.6; shot 06-scaled-client-menu
xdotool key Escape; sleep 0.3
# Back to Program Manager, by its title bar.
xdotool mousemove 700 100 click 1; sleep 0.3
run "xterm -geometry 60x12 -fa Monospace -fs 9"; sleep 2.5
xdotool mousemove 700 700; sleep 0.3; shot 07-scaled-xterm
xdotool mousemove 1374 500; sleep 0.3; shot 08-scaled-resize-pointer
