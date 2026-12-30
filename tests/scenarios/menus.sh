# Program Manager menus, the system menu and a couple of dialogs.
shot 01-start
xdotool mousemove 80 68 click 1; sleep 0.5; shot 02-file-menu
xdotool key Right; sleep 0.3; shot 03-options-menu
xdotool key Right; sleep 0.3; shot 04-window-menu
xdotool key Right; sleep 0.3; shot 05-help-menu
xdotool key Escape; sleep 0.3
xdotool mousemove 61 49 click 1; sleep 0.5; shot 06-system-menu
xdotool key Escape; sleep 0.3
xdotool key alt+f; sleep 0.3; xdotool key n; sleep 0.5; shot 07-new-object
xdotool key Return; sleep 0.5; shot 08-item-properties
xdotool key Escape; sleep 0.3
xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.5; shot 09-run
xdotool key alt+b; sleep 0.6; shot 10-browse
xdotool key Escape; sleep 0.3; xdotool key Escape; sleep 0.3
xdotool key alt+f; sleep 0.3; xdotool key x; sleep 0.5; shot 11-exit
xdotool key Escape; sleep 0.3
xdotool key ctrl+Escape; sleep 0.5; shot 12-task-list
xdotool key Escape; sleep 0.3
xdotool key alt+h; sleep 0.3; xdotool key a; sleep 0.5; shot 13-about
