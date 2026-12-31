# Drives window, against a stand-in for the disk service
# (tests/fake-udisks.py). Run with FAKE_UDISKS=1.
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
shot 01-starts-as-icon
xdotool mousemove 112 712 click --repeat 2 --delay 80 1; sleep 1; shot 02-opened

# The memory card may not be mounted: the refusal is reported.
click 571 145 1; shot 03-mount-refused
xdotool key Return; sleep 0.3

# A partition of the USB stick is mounted and unmounted again.
click 250 154; shot 04-photos-selected
click 571 145 1; shot 05-photos-mounted
click 571 145 1; shot 06-photos-unmounted

# A drive in use cannot be unmounted.
click 250 167; click 571 145 1; shot 07-unmount-busy
xdotool key Return; sleep 0.3

# An encrypted drive and a blank one are listed but cannot be mounted.
click 250 180; shot 08-encrypted
click 250 193; shot 09-unformatted

# A drive plugged in while the window is open joins the list, with nothing
# else said; a double click mounts it; pulling it out removes it.
disks plug; sleep 1.5; shot 10-plugged-in
xdotool mousemove 250 206 click --repeat 2 --delay 80 1; sleep 1; shot 11-new-stick-mounted
disks unplug; sleep 1.5; shot 12-unplugged

# Keyboard: Alt+D for the list, arrows, Alt+M to mount, Alt+U to unmount, Tab.
xdotool key alt+d Home Down; sleep 0.3; xdotool key alt+m; sleep 1; shot 13-keyboard-mount
xdotool key alt+u; sleep 1; xdotool key Tab Tab; sleep 0.3; shot 14-keyboard-unmounted-focus-moved

# Close and Alt+F4 both put it back as an icon.
click 571 200 1; shot 15-closed-to-icon
xdotool mousemove 112 712 click --repeat 2 --delay 80 1; sleep 1
xdotool key alt+F4; sleep 1; shot 16-alt-f4-to-icon

# Plugging a drive in while it is an icon shows nothing at all.
disks plug; sleep 2; shot 17-plugged-while-icon
xdotool mousemove 112 712 click --repeat 2 --delay 80 1; sleep 1; shot 18-reopened-lists-it
disks quit
