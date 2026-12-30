# Application windows: frame, move, maximize, minimize, switching.
client "$WIN31DE_BUILD/win31de-demo-client"; sleep 2; shot 01-client
# Drag the window by its title bar.
xdotool mousemove 300 85 mousedown 1 mousemove 420 300 mousemove 520 380 mouseup 1; sleep 0.5; shot 02-moved
client foot; sleep 2; shot 03-two-clients
xdotool type 'echo hello from foot'; xdotool key Return; sleep 0.5
# Alt+Tab: hold Alt, press Tab, look, release.
xdotool keydown alt key Tab; sleep 0.4; shot 04-alt-tab; xdotool keyup alt; sleep 0.4; shot 05-switched
xdotool key ctrl+Escape; sleep 0.5; shot 06-task-list
xdotool key Escape; sleep 0.3
xdotool key alt+space; sleep 0.4; shot 07-system-menu
xdotool key x; sleep 0.6; shot 08-maximized
xdotool key alt+space; sleep 0.3; xdotool key n; sleep 0.6; shot 09-minimized
xdotool key ctrl+Escape; sleep 0.4; xdotool key alt+t; sleep 0.6; shot 10-tiled
