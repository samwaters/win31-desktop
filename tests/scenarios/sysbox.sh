# The system menu box: one click opens the menu, a quick second click closes
# the window, a slow second click only closes the menu.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.5}"; }
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
dclick 176 202; shot 01-control-panel
client "$WIN31DE_BUILD/win31de-demo-client"; sleep 2; shot 02-client

# An application: menu on one click, still there after a slow second click,
# closed by a double-click.
click 133 84; shot 03-menu-on-one-click
sleep 1; click 133 84; shot 04-slow-second-click-keeps-window
dclick 133 84; shot 05-client-closed

# One of the desktop's own windows.
dclick 109 85; shot 06-control-panel-closed

# A menu opened from the keyboard is only closed by a click on the box.
xdotool key alt+space; sleep 0.4; click 61 49; shot 07-keyboard-menu-then-click

# A group window closes to its icon; so does a maximized one, whose box is in
# the menu bar.
dclick 73 98; shot 08-group-to-icon
xdotool key alt+w 1; sleep 0.5; click 470 98 0.6; shot 09-group-maximized
dclick 61 68; shot 10-maximized-group-to-icon

# Network closes to its icon.
dclick 38 712 1; shot 11-network-open
dclick 160 69; shot 12-network-to-icon

# Program Manager asks before ending the session.
dclick 61 49; shot 13-exit-windows
xdotool key Escape; sleep 0.4

# An X11 program.
xdisplay=$(ls /tmp/.X11-unix | grep -v X99 | head -1 | sed 's/^X/:/')
DISPLAY=$xdisplay xterm -geometry 60x12 -fa Monospace -fs 9 >>out/clients.log 2>&1 &
sleep 2.5; shot 14-xterm
dclick 157 108; shot 15-xterm-closed
