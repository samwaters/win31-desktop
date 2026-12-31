# A short tour that does not depend on which programs are installed, for
# trying an installed package:
#   sh scripts/headless-session.sh /usr/bin out/package tests/scenarios/package.sh
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
shot 01-desktop
# Program Manager's system menu box, double-clicked.
dclick 61 49; shot 02-exit-windows
xdotool key Escape; sleep 0.4
# File > Run starts a Wayland program, which gets a frame and a system menu.
xdotool key alt+f r; sleep 0.5; xdotool type "$(cd "$WIN31DE_BUILD" && pwd)/win31de-demo-client"; shot 03-run
xdotool key Return; sleep 2.5; shot 04-client
xdotool key alt+space; sleep 0.5; shot 05-system-menu
xdotool key c; sleep 0.8; shot 06-client-closed
# Control Panel, by its name in the Main group.
xdotool key alt+w 1; sleep 0.5; xdotool key c Return; sleep 1; shot 07-control-panel
