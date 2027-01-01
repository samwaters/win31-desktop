# An X11 program started from the Run dialog: pop-up menu placement before
# and after a move, resize, maximize, minimize, restore and Alt+F4.
xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.4; xdotool type 'xterm -geometry 60x12'; xdotool key Return; sleep 2.5
xdotool mousemove 300 150 keydown ctrl mousedown 1; sleep 0.7; shot 01-xterm-menu
xdotool mouseup 1 keyup ctrl; sleep 0.3
xdotool mousemove 300 82 mousedown 1; sleep 0.1; xdotool mousemove 400 190; sleep 0.1; xdotool mousemove 500 300; sleep 0.2; xdotool mouseup 1; sleep 0.4
xdotool mousemove 520 380 keydown ctrl mousedown 1; sleep 0.7; shot 02-menu-after-move
xdotool mouseup 1 keyup ctrl; sleep 0.3
xdotool mousemove 752 487 mousedown 1; sleep 0.1; xdotool mousemove 780 510; sleep 0.1; xdotool mousemove 800 540; sleep 0.3; xdotool mouseup 1; sleep 0.6; shot 03-resized
xdotool mousemove 500 300 click --repeat 2 --delay 80 1; sleep 0.8; shot 04-maximized
xdotool mousemove 500 10 click --repeat 2 --delay 80 1; sleep 0.8; shot 05-restored
xdotool key alt+space; sleep 0.3; xdotool key n; sleep 0.5; shot 06-minimized
xdotool mousemove 262 715 click --repeat 2 --delay 80 1; sleep 0.6; xdotool type 'echo back'; xdotool key Return; sleep 0.4; shot 07-icon-restored
xdotool key alt+F4; sleep 0.8; shot 08-closed
