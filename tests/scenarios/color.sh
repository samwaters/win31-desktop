# Control Panel's Color item.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
dclick 176 202
xdotool key c Return; sleep 0.8; shot 01-color-dialog
xdotool key Down Down Down Down Down Down Down Down; sleep 0.4; shot 02-hotdog-stand
xdotool key alt+p; sleep 0.6; shot 03-palette-open

# Clicking the sample names the element; a basic colour then colours it.
click 440 296; shot 04-title-bar-element
click 731 292; shot 05-green-title

# A custom colour: typed as hue, saturation and luminosity, added to the
# first custom box, then used.
click 780 469 0.8; shot 06-selector
xdotool key ctrl+a; xdotool type 200; xdotool key Tab ctrl+a; xdotool type 240; xdotool key Tab ctrl+a; xdotool type 120
sleep 0.4; shot 07-selector-typed
xdotool key alt+a; sleep 0.3; xdotool key alt+c; sleep 0.4; shot 08-custom-added
click 673 414; shot 09-custom-used

# Saved under a name, applied, and found again on reopening.
click 454 230 0.6; xdotool type "My Scheme"; sleep 0.3; shot 10-save-scheme
xdotool key Return; sleep 0.5; shot 11-scheme-saved
click 429 469 0.8; shot 12-colours-applied
xdotool key Return; sleep 0.8; shot 13-reopened
xdotool key alt+m; sleep 0.5; shot 14-remove-asked
xdotool key y; sleep 0.5; shot 15-removed
xdotool key alt+s Home; sleep 0.2
for n in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do xdotool key Up; done
sleep 0.3; shot 16-windows-default-chosen
xdotool key Return; sleep 0.8; shot 17-default-applied
cp "$HOME/.config/win31de/win31de.ini" "$out/settings.ini"
