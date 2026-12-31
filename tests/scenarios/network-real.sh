# Network window against a real NetworkManager (see scripts/network-session.sh):
# a saved wired connection is brought up and taken down again.
xdotool mousemove 37 712 click --repeat 2 --delay 80 1; sleep 1.5; shot 01-opened
# Alt+C to the list, T picks "Test wired", Alt+O connects.
xdotool key alt+c; xdotool key t; sleep 0.3; shot 02-selected
xdotool key alt+o; sleep 6; shot 03-connected
xdotool key alt+c; xdotool key t; xdotool key alt+d; sleep 6; shot 04-disconnected
