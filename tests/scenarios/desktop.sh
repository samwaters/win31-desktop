# Control Panel's Desktop item.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
mkdir -p "$HOME/.local/share/win31de/wallpapers"
convert -size 96x64 gradient:navy-yellow "$HOME/.local/share/win31de/wallpapers/sample.bmp"
convert -size 800x500 gradient:maroon-white "$HOME/.local/share/win31de/wallpapers/big.bmp"
dclick 176 202
xdotool key d Return; sleep 0.6; shot 01-desktop-dialog

# A pattern from the list, applied by OK.
click 542 193; shot 02-pattern-list
xdotool key Escape; sleep 0.2
xdotool key Down Down Down Down Down Down Down Down; sleep 0.3; shot 03-pattern-chosen
xdotool key Return; sleep 0.6; shot 04-pattern-on-desktop

# Edit Pattern.
xdotool key Return; sleep 0.6
xdotool key alt+p; sleep 0.6; shot 05-edit-pattern
click 449 254; click 469 254; shot 06-dots-painted
click 499 223; xdotool key ctrl+a; xdotool type Spots; sleep 0.3; shot 07-new-name
click 648 328; shot 08-added
click 648 222; shot 09-new-pattern-selected
click 641 174 0.6; shot 10-new-pattern-on-desktop

# Wallpaper, tiled and then centred over the pattern.
xdotool key Return; sleep 0.6
xdotool key alt+f ctrl+a; xdotool type sample.bmp; xdotool key alt+t; sleep 0.3; shot 11-wallpaper-typed
xdotool key Return; sleep 0.6; shot 12-wallpaper-tiled
xdotool key Return; sleep 0.6; xdotool key alt+f ctrl+a; xdotool type big.bmp; xdotool key alt+c Return; sleep 0.6; shot 13-wallpaper-centred

# A wallpaper that is not there, and a border width out of range.
xdotool key Return; sleep 0.6
xdotool key alt+f ctrl+a; xdotool type nosuch.bmp; xdotool key Return; sleep 0.5; shot 14-wallpaper-missing
xdotool key Return; sleep 0.3
xdotool key ctrl+a; xdotool type "(None)"
xdotool key alt+b ctrl+a; xdotool type 99; xdotool key Return; sleep 0.5; shot 15-border-out-of-range
xdotool key Return; sleep 0.3

# Thick borders, a sizing grid, wide icon spacing, titles on one line.
xdotool type 8
xdotool key alt+g ctrl+a; xdotool type 2
xdotool key alt+s ctrl+a; xdotool type 100
xdotool key alt+w; sleep 0.3; shot 16-metrics-typed
xdotool key Return; sleep 0.6; shot 17-metrics-applied

# Screen savers: Test shows one until the mouse moves or a key is pressed.
xdotool key Return; sleep 0.6
xdotool key alt+a Down Down Down Down alt+e; sleep 2; shot 18-starfield
xdotool mousemove 700 600; sleep 0.5; shot 19-back-from-saver
xdotool key alt+u; sleep 0.5; shot 20-starfield-setup
xdotool key Escape; sleep 0.3
xdotool key alt+a Up alt+e; sleep 2; shot 21-mystify
xdotool key space; sleep 0.5
xdotool key alt+a Up alt+u; sleep 0.5
xdotool key alt+t ctrl+a; xdotool type "Hello from Win31DE"; sleep 0.3; shot 22-marquee-setup
xdotool key Return; sleep 0.4
xdotool key alt+e; sleep 4; shot 23-marquee
xdotool mousemove 500 500 click 1; sleep 0.5

# Blank Screen after a minute, slower cursor, and Alt+Tab without its box.
xdotool key alt+a Up alt+d ctrl+a; xdotool type 1
xdotool key alt+l
for n in 1 2 3 4 5 6 7 8 9 10; do click 527 470 0.1; done
shot 24-saver-and-blink
click 641 174 0.6
xdotool key alt+Tab; sleep 0.6; shot 25-alt-tab-switches-at-once
sleep 62; shot 26-blank-after-a-minute
xdotool key shift; sleep 0.6; shot 27-key-ends-saver
click 655 50 0.6; shot 28-title-on-one-line
