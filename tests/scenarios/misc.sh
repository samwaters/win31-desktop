# Remaining checks: resizing an X11 window, Alt+Esc, Alt+F4 on a Wayland
# client, Minimize on Use, and the StartUp group after a restart.
xdisplay=$(ls /tmp/.X11-unix | grep -v X99 | head -1 | sed 's/^X/:/')
DISPLAY=$xdisplay xclock -geometry 200x200 >>"$out/clients.log" 2>&1 &
sleep 2.5
xdotool mousemove 328 297 mousedown 1; sleep 0.1; xdotool mousemove 360 330; sleep 0.1; xdotool mousemove 400 380; sleep 0.3; xdotool mouseup 1; sleep 0.8; shot 01-x11-resized-corner
xdotool mousemove 121 200 mousedown 1; sleep 0.1; xdotool mousemove 100 200; sleep 0.1; xdotool mousemove 80 200; sleep 0.3; xdotool mouseup 1; sleep 0.8; shot 02-x11-resized-left
xdotool key alt+Escape; sleep 0.5; shot 03-alt-esc
client "$WIN31DE_BUILD/win31de-demo-client"; sleep 2; shot 04-wayland-client
xdotool key alt+F4; sleep 0.8; shot 05-client-closed
# Program Manager is active again: turn on Minimize on Use and start XTerm.
xdotool mousemove 300 40 click 1; sleep 0.3
xdotool key alt+o; sleep 0.3; xdotool key m; sleep 0.3
xdotool mousemove 104 205 click --repeat 2 --delay 80 1; sleep 2.5; shot 06-minimize-on-use
xdotool key alt+F4; sleep 0.8
# Leave, put a clock in the StartUp group, and start again.
xdotool mousemove 262 715 click --repeat 2 --delay 80 1; sleep 0.6
xdotool key alt+f; sleep 0.3; xdotool key x; sleep 0.4; xdotool key Return; sleep 1.5
python3 - <<'PY'
import json, os
path = os.path.expanduser('~/.config/win31de/progman.json')
state = json.load(open(path))
startup = next(g for g in state['groups'] if g['name'] == 'StartUp')
state['items'].append({'iid': state['nextId'], 'gid': startup['gid'], 'name': 'Clock', 'command': 'xclock -geometry 180x180',
                       'workingDir': '', 'icon': '', 'runMinimized': False, 'terminal': False, 'x': 20, 'y': 10})
state['nextId'] += 1
json.dump(state, open(path, 'w'))
print('minimizeOnUse saved as', state['options']['minimizeOnUse'])
PY
QT_QPA_PLATFORM=xcb "$WIN31DE_BUILD/win31de-compositor" --size "${SCREEN:-1024x768}" $WIN31DE_OPTIONS >"$out/compositor2.log" 2>&1 &
second=$!
sleep 5; shot 07-startup-group
kill $second 2>/dev/null || true
