# Program Manager: group windows, drag and drop, the dialogs, saved state.
dbl() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; }
dbl 90 415; sleep 0.6; shot 01-group-restored
# Drag XTerm from Main (behind) -- first bring Main forward by its visible edge.
xdotool mousemove 70 200 click 1; sleep 0.3
xdotool mousemove 101 201 mousedown 1; sleep 0.1
xdotool mousemove 140 230; sleep 0.1; xdotool mousemove 300 300; sleep 0.2; shot 02-dragging
xdotool mousemove 420 300; sleep 0.1; xdotool mouseup 1; sleep 0.4; shot 03-dropped
# Maximize the active group with its button, then restore from the menu bar.
xdotool key ctrl+F6; sleep 0.3; shot 04-next-group
xdotool mousemove 489 123 click 1; sleep 0.5; shot 05-group-maximized
xdotool mousemove 674 69 click 1; sleep 0.5; shot 06-group-restored
xdotool key ctrl+F4; sleep 0.4; shot 07-group-minimized
# New group.
xdotool key alt+f; sleep 0.3; xdotool key n; sleep 0.4; xdotool key alt+g; sleep 0.2; xdotool key Return; sleep 0.4
xdotool type 'Test Group'; sleep 0.2; shot 08-group-properties
xdotool key Return; sleep 0.5
# New item in it, with a different icon.
xdotool key alt+f; sleep 0.3; xdotool key n; sleep 0.4; xdotool key Return; sleep 0.4
xdotool type 'Demo'; xdotool key Tab; xdotool type "/src/$WIN31DE_BUILD/win31de-demo-client"
xdotool key alt+i; sleep 0.6; shot 09-change-icon
xdotool key Right Right Right; sleep 0.2; xdotool key Return; sleep 0.4; shot 10-item-filled
xdotool key alt+d; sleep 0.2; xdotool key Return; sleep 0.5; shot 11-item-added
xdotool key Return; sleep 2; shot 12-launched
xdotool keydown alt key Tab; sleep 0.2; xdotool keyup alt; sleep 0.4
xdotool key shift+F4; sleep 0.5; shot 13-groups-tiled
xdotool key alt+f; sleep 0.3; xdotool key x; sleep 0.4; xdotool key Return; sleep 1
cat "$HOME/.config/win31de/progman.json" | head -40 > "$out/state-head.txt"
QT_QPA_PLATFORM=xcb "$WIN31DE_BUILD/win31de-compositor" --size "${SCREEN:-1024x768}" $WIN31DE_OPTIONS >"$out/compositor2.log" 2>&1 &
second=$!
sleep 3; shot 14-restarted
kill $second
