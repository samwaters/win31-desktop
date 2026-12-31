# Program groups by category, with the applications' own icons. Run with
# HOME_SEED=tests/seeds/apps (a fresh setup) or tests/seeds/old-groups (a
# setup saved by an earlier version, with one Applications group).
shot 01-start
number=1
for name in main accessories games startup five six seven eight nine; do
    xdotool key alt+w
    sleep 0.3
    [ "$number" = 1 ] && shot 02-window-menu
    xdotool key "$number"
    sleep 0.5
    shot "1$number-group-$number"
    xdotool key ctrl+F4
    sleep 0.2
    number=$((number + 1))
done
xdotool key alt+w
sleep 0.3
xdotool key Down Down Down Down Down Down Down Down Down Down Down Down
sleep 0.3
shot 30-window-menu-end
xdotool key Escape Escape
cp "$HOME/.config/win31de/progman.json" "$out/progman.json"
