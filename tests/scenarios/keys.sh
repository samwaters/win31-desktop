# Menus and dialogs by keyboard alone, as on a machine with no pointer:
# nothing is clicked first.
xdotool mousemove 900 600
shot 01-start
xdotool key Alt_L; sleep 0.4; shot 02-alt-alone
xdotool key o; sleep 0.4; shot 03-then-o
xdotool key Escape; sleep 0.4; shot 04-escape-once
xdotool key Right; sleep 0.3; xdotool key Down; sleep 0.4; shot 05-right-down
xdotool key Escape; sleep 0.2; xdotool key Escape; sleep 0.4; shot 06-escape-twice
xdotool key alt+f; sleep 0.4; shot 07-alt-f
xdotool key m; sleep 0.4; shot 08-disabled-letter
xdotool key alt+h; sleep 0.4; shot 09-alt-h
xdotool key Alt_L; sleep 0.4; shot 10-alt-closes
xdotool key F10; sleep 0.3; xdotool key w; sleep 0.4; shot 11-f10-w
xdotool key Escape Escape; sleep 0.3
xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.5
xdotool key Tab Tab; sleep 0.3; shot 12-run-focus-on-button
xdotool key b; sleep 0.6; shot 13-plain-b-browse
xdotool key Escape; sleep 0.3; xdotool key Escape; sleep 0.3
xdotool key alt+space; sleep 0.4; xdotool key n; sleep 0.5; shot 14-minimized
xdotool key alt+space; sleep 0.4; shot 15-icon-menu
xdotool key r; sleep 0.5; shot 16-restored
