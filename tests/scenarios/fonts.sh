# Control Panel's Fonts item: the list and sample, Add Fonts, Remove Font and
# the TrueType options.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
dclick() { xdotool mousemove "$1" "$2" click --repeat 2 --delay 80 1; sleep "${3:-0.8}"; }
state() {
    {
        echo "== $1"
        echo "-- font directory"; ls -l "$HOME/.local/share/fonts" 2>&1 || true
        echo "-- rules"; cat "$HOME/.config/fontconfig/conf.d/60-win31de.conf" 2>&1 || true
        echo "-- fc-list"; fc-list --format '%{family[0]} %{style[0]} %{file}\n' | sort
        echo "-- settings"; grep -A3 '^\[TrueType\]' "$HOME/.config/win31de/win31de.ini" 2>&1 || true
        echo
    } >>"$out/fonts-state.txt"
}
mkdir -p "$HOME/newfonts"
cp /usr/share/wine/fonts/tahoma.ttf /usr/share/wine/fonts/symbol.ttf /usr/share/wine/fonts/courier.ttf \
    /usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf "$HOME/newfonts/"
rm -f "$out/fonts-state.txt"

dclick 176 202
xdotool key f Return; sleep 1; shot 01-fonts
xdotool key Down Down Down Down; sleep 0.6; shot 02-another-font
xdotool key shift+Down; sleep 0.4; shot 03-two-selected

# Add Fonts: the home directory has no fonts; newfonts has four files.
xdotool key alt+a; sleep 1; shot 04-add-home
xdotool key alt+d Down Down; sleep 0.3; xdotool key Return; sleep 1.2; shot 05-add-newfonts
xdotool key alt+s; sleep 0.4; shot 06-all-selected
xdotool key Return; sleep 2.5; shot 07-first-message
xdotool key Return; sleep 2.5; shot 08-after-first-message
xdotool key Return; sleep 2.5; shot 09-after-second-message
state "after adding"

# Remove Tahoma and delete its file.
xdotool key alt+f; sleep 0.2; xdotool key t; sleep 0.5; shot 10-tahoma
xdotool key alt+r; sleep 0.6; shot 11-remove-asked
xdotool key alt+d; sleep 0.3; shot 12-delete-ticked
xdotool key y; sleep 1.5; shot 13-tahoma-removed
state "after removing Tahoma with its file"

# Remove a font that belongs to the system: it is turned away by a rule.
xdotool key alt+f; sleep 0.2; xdotool key Home; sleep 0.3
xdotool key alt+r; sleep 0.6; xdotool key y; sleep 1.5; shot 14-system-font-removed
state "after removing the first Liberation font"

# Add it again from where it is.
xdotool key alt+a; sleep 1
xdotool key alt+v Down; sleep 1; shot 15-add-root
xdotool key alt+d u Return; sleep 0.8
xdotool key s s Return; sleep 0.8
xdotool key f f f Return; sleep 0.8
xdotool key t Return; sleep 0.8
xdotool key l Return; sleep 1.5; shot 16-add-liberation
xdotool key alt+f Home; sleep 0.3; shot 17-first-chosen
xdotool key Return; sleep 2; shot 18-readmitted
state "after adding it again"

# TrueType options.
xdotool key alt+t; sleep 0.6; shot 19-truetype
xdotool key alt+s; sleep 0.3; xdotool key Return; sleep 1; shot 20-only-truetype
state "show only TrueType"
xdotool key alt+t; sleep 0.6; xdotool key alt+e; sleep 0.3; shot 21-truetype-off
xdotool key Return; sleep 1; shot 22-restart-asked
xdotool key Return; sleep 1; shot 23-no-truetype-fonts
state "TrueType off"
xdotool key alt+t; sleep 0.6; xdotool key alt+e; sleep 0.3; xdotool key Return; sleep 1
xdotool key Return; sleep 1; shot 24-truetype-on-again
state "TrueType on again"

# Added without copying: the font directory gets a link to the file.
xdotool key alt+a; sleep 1
xdotool key alt+v Down Down; sleep 1
xdotool key alt+d Down Down; sleep 0.3; xdotool key Return; sleep 1.2
xdotool key alt+c; sleep 0.3; xdotool key alt+f; sleep 0.2; xdotool key t; sleep 0.3; shot 25-add-without-copying
xdotool key Return; sleep 2; shot 26-added-as-link
state "after adding Tahoma without copying"

# Two fonts removed with "Yes to All", files kept.
xdotool key alt+f; sleep 0.2; xdotool key End shift+Up; sleep 0.4
xdotool key alt+r; sleep 0.6; shot 27-remove-two
xdotool key alt+a; sleep 1.5; shot 28-both-removed
state "after removing Symbol and Tahoma, files kept"
xdotool key Escape; sleep 0.5; shot 29-closed
