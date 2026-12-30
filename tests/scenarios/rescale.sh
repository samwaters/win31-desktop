# Changing the size of the desktop while it runs: Ctrl+Alt with +, - and 0.
# Run with SCREEN=2048x1536, where up to three times the original size fits.
run() {
    xdotool key alt+f; sleep 0.3; xdotool key r; sleep 0.5
    xdotool type "$1"; xdotool key Return
}
xdisplay=$(ls /tmp/.X11-unix | grep -v X99 | head -1 | sed "s/^X/:/")
size() { DISPLAY=$xdisplay xdpyinfo | sed -n 's/ *dimensions: *//p' >>"$out/sizes.txt"; }
settings="$HOME/.config/win31de/win31de.ini"
run "/src/$WIN31DE_BUILD/win31de-demo-client"; sleep 2.5
# Back to Program Manager, by its title bar.
xdotool mousemove 350 50 click 1; sleep 0.3
run "xclock -geometry 150x150"; sleep 2.5
shot 01-original; size
xdotool key ctrl+alt+equal; sleep 1.5; shot 02-twice; size
cat "$settings" >>"$out/sizes.txt"
xdotool key ctrl+alt+equal; sleep 1.5; shot 03-three-times; size
xdotool key ctrl+alt+equal; sleep 1; shot 04-no-further; size
xdotool key ctrl+alt+minus; sleep 1.5; shot 05-back-to-twice; size
xdotool key ctrl+alt+0; sleep 1.5; shot 06-automatic; size
cat "$settings" >>"$out/sizes.txt" 2>&1 || true
