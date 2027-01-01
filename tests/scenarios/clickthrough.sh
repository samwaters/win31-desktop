# A click on an empty part of a window stops there. With an application
# behind Program Manager, clicks on Program Manager's own empty space and on
# the empty space of a group window must leave the application behind, and a
# double-click there must not count as one on the desktop (which would bring
# up the Task List).
client "$WIN31DE_BUILD/win31de-demo-client"; sleep 2.5
shot 01-application-in-front
# Program Manager's title bar, to bring it in front of the application.
xdotool mousemove 300 50 click 1; sleep 0.6
shot 02-program-manager-in-front
# Empty space of the Main group window, over the application.
xdotool mousemove 215 270 click 1; sleep 0.6
shot 03-clicked-empty-group-space
xdotool click --repeat 2 --delay 80 1; sleep 0.8
shot 04-double-clicked-empty-group-space
# Empty space of Program Manager itself, beside the group window.
xdotool mousemove 500 300 click 1; sleep 0.6
shot 05-clicked-empty-workspace
xdotool click --repeat 2 --delay 80 1; sleep 0.8
shot 06-double-clicked-empty-workspace
# Right and middle buttons as well.
xdotool click 3; sleep 0.4; xdotool click 2; sleep 0.6
shot 07-other-buttons
# The application is still reached where it shows.
xdotool mousemove 800 400 click 1; sleep 0.6
shot 08-application-clicked
