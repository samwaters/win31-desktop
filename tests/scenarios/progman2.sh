# Program Manager: keyboard selection, Copy, Move, Delete, Auto Arrange,
# Browse, moving a window from the keyboard, desktop icons, Run Minimized.
xdotool mousemove 101 201 click 1; sleep 0.3; xdotool key Up; sleep 0.2; xdotool key Right Right; sleep 0.3; shot 01-keyboard-selection
xdotool key F8; sleep 0.5; xdotool key Down; sleep 0.2; shot 02-copy-dialog
xdotool key Return; sleep 0.4
xdotool key F7; sleep 0.5; shot 03-move-dialog
xdotool key Return; sleep 0.4
xdotool mousemove 326 129 click 1; sleep 0.3; xdotool key Delete; sleep 0.5; shot 04-delete-confirm
xdotool key y; sleep 0.4
xdotool key alt+o; sleep 0.3; xdotool key a; sleep 0.5; shot 05-auto-arranged
xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.4; xdotool key alt+b; sleep 0.6; shot 06-browse
xdotool key alt+t; sleep 0.2; xdotool key Down; sleep 0.5; shot 07-browse-applications
xdotool key Tab Tab Tab Tab Down Down; sleep 0.3; xdotool key Return; sleep 0.5; shot 08-run-filled
xdotool key Escape; sleep 0.3
xdotool key alt+space; sleep 0.3; xdotool key m; sleep 0.2; xdotool key Right Right Right Right Right Down Down Down; xdotool key Return; sleep 0.4; shot 09-moved-by-keyboard
xdotool key alt+space; sleep 0.3; xdotool key n; sleep 0.5
xdotool mousemove 112 715 click 1; sleep 0.5; shot 10-icon-menu
xdotool key Escape; sleep 0.3
xdotool mousemove 112 715 click --repeat 2 --delay 80 1; sleep 0.5
xdotool mousemove 900 600 click --repeat 2 --delay 80 1; sleep 0.5; shot 11-desktop-double-click
xdotool key Escape; sleep 0.3
xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.4
xdotool type "/src/$WIN31DE_BUILD/win31de-demo-client"; xdotool key alt+m; sleep 0.2; xdotool key Return; sleep 2.5; shot 12-run-minimized
cp "$HOME/.config/win31de/progman.json" "$out/state.json"
