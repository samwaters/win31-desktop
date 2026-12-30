# The pointer the desktop draws: one shot per shape.
xdotool mousemove 400 300; sleep 0.3; shot 01-arrow
xdotool mousemove 686 250; sleep 0.3; shot 02-size-horizontal
xdotool mousemove 300 474; sleep 0.3; shot 03-size-vertical
xdotool mousemove 685 473; sleep 0.3; shot 04-size-diagonal
xdotool mousemove 685 38; sleep 0.3; shot 05-size-other-diagonal
xdotool mousemove 400 300; sleep 0.2
xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.5
xdotool mousemove 450 278; sleep 0.3; shot 06-ibeam
# A slow start, so the hourglass stays up long enough to photograph.
xdotool type "sh -c 'sleep 1.5; exec xclock -geometry 200x200'"; xdotool mousemove 800 600; xdotool key Return; sleep 0.6; shot 07-hourglass
sleep 3.5; shot 08-after-launch
xdotool mousemove 870 420; sleep 0.3; shot 09-over-x11
xdotool key alt+space; sleep 0.4; xdotool key m; sleep 0.4; shot 10-move-mode
xdotool key Escape; sleep 0.3
