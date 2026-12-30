# Keyboard focus follows the active window between an application and
# Program Manager, including after the application had a menu open.
# Clicking Program Manager raises it over the application, so the way back
# is Alt+Tab.
run() {
    xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.5
    xdotool type "$1"; xdotool key Return
}
run "/src/$WIN31DE_BUILD/win31de-demo-client"; sleep 2.5
xdotool mousemove 325 171 click 1; sleep 0.3; xdotool type 'abc'; sleep 0.3; shot 01-typed-in-client
xdotool mousemove 350 50 click 1; sleep 0.4
xdotool key alt+f; sleep 0.5; shot 02-program-manager-menu
xdotool key Escape; sleep 0.2; xdotool key Escape; sleep 0.3
xdotool key alt+Tab; sleep 0.6
# Open and close the application's own menu, then go to Program Manager again.
xdotool mousemove 140 104 click 1; sleep 0.6; shot 03-client-menu
xdotool key Escape; sleep 0.4; shot 04-client-menu-closed
# The first Escape leaves the application's menu bar selected; the second
# gives the keys back to its text field.
xdotool key Escape; sleep 0.2
xdotool mousemove 350 50 click 1; sleep 0.4
xdotool key alt+f; sleep 0.5; shot 05-program-manager-menu-again
xdotool key Escape; sleep 0.2; xdotool key Escape; sleep 0.3
# And back to the application, which takes the keys again.
xdotool key alt+Tab; sleep 0.6
xdotool type 'def'; sleep 0.3; shot 06-typed-in-client-again
xdotool key alt+f; sleep 0.5; shot 07-client-menu-by-keyboard
