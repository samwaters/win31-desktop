# A window behind another must not react to the pointer. A text view shows an
# I-beam pointer while the mouse is over it; with Program Manager in front of
# it the pointer has to stay an arrow.
seq 1 400 | sed 's/^/Line number /' > /tmp/hover-lines.txt
client zenity --text-info --filename=/tmp/hover-lines.txt --width=420 --height=300
sleep 3
xdotool mousemove 330 250
sleep 0.5
shot 01-over-the-application
# Bring Program Manager in front by its title bar, then go back to the spot.
xdotool mousemove 600 44 click 1
sleep 0.5
xdotool mousemove 332 252
sleep 0.5
shot 02-program-manager-in-front
# The same spot with a menu open over the application.
xdotool key alt+Tab
sleep 0.5
xdotool mousemove 330 250
sleep 0.3
shot 03-application-in-front-again
