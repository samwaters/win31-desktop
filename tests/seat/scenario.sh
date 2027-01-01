# Seat input: everything here is typed and clicked on virtual devices that the
# desktop's user may not open, so it only works if the seat opens them.
shot 01-start

# The mouse moves the pointer.
at 500 400
shot 02-pointer-placed
input move 120 60
shot 03-pointer-moved-by-mouse

# A click opens a menu, and the arrow keys and Return work in it.
at 72 68
input click left
shot 04-file-menu-by-click
input tap ESC ESC

# Alt+F then R: File, Run. Then type a command line.
input chord LEFTALT F
input tap R
shot 05-run-dialog-by-keys
input tap X C L O C K
input down LEFTSHIFT
input tap A
input up LEFTSHIFT
shot 06-typed-text
input tap ESC

# Switching to another session and back: the keys held for the switch must
# not be stuck down afterwards, and input must work again.
# seatd without virtual terminals numbers sessions from 0 in the order they
# join. The desktop ignores a switch to the terminal the machine is already
# showing, which here is the container host's tty1, so a throwaway session
# uses up number 1 and the real one is reached with F2.
runuser -u tester -- env LIBSEAT_BACKEND=seatd /tmp/other-session 0 >/dev/null 2>&1 &
sleep 0.5
pkill -f '/tmp/other-session 0' || true
sleep 0.5
runuser -u tester -- env LIBSEAT_BACKEND=seatd /tmp/other-session 3 >"$out/other-session.log" 2>&1 &
sleep 1
input chord LEFTCTRL LEFTALT F2
sleep 1
at 300 300
input tap F
shot 07-while-switched-away
sleep 4
cat "$out/other-session.log"
at 200 500
shot 08-switched-back-pointer
input tap F
shot 09-plain-key-after-switch
input chord LEFTALT F
shot 10-file-menu-after-switch
input tap ESC ESC

# The wheel scrolls a list: Control Panel, Settings, Fonts.
at 176 202
input dclick left
sleep 0.5
input chord LEFTALT S
input tap F
sleep 1
shot 11-fonts-list
at 450 230
input wheel -3
shot 12-wheel-scrolled-down
input wheel 1
shot 13-wheel-scrolled-up
input tap ESC

# Tap to Click: off to begin with, so a tap on a menu title does nothing.
# Control Panel's Mouse item offers it because there is a touch pad.
sleep 0.5
at 72 68
input fingertap
shot 14-tap-ignored-while-off
input chord LEFTALT S
input tap M
sleep 1
shot 15-mouse-dialog
input chord LEFTALT A
shot 16-tap-to-click-ticked
input tap ENTER
sleep 0.5
at 72 68
input fingertap
shot 17-tap-opens-menu
input tap ESC ESC

# Two fingers on the touch pad scroll an application by as little or as much
# as they move: a few millimetres first, then most of the pad and back.
seq -f 'Line %g of the text being scrolled' 1 200 >/tmp/lines.txt
chmod 644 /tmp/lines.txt
runuser -u tester -- env XDG_RUNTIME_DIR="$runtime" WAYLAND_DISPLAY=win31de-0 GDK_BACKEND=wayland \
    GTK_A11Y=none NO_AT_BRIDGE=1 GSETTINGS_BACKEND=memory WAYLAND_DEBUG=1 \
    zenity --text-info --filename=/tmp/lines.txt --width=420 --height=320 >"$out/zenity.log" 2>&1 &
sleep 4
shot 18-text-window
at 400 300
input fingers 40 20
sleep 1
shot 19-fingers-moved-a-little
input fingers 40 20
sleep 1
shot 20-and-a-little-more
input fingers 400 60
sleep 2
shot 21-fingers-moved-far
input fingers -500 60
sleep 2
shot 22-fingers-moved-back
grep -c 'wl_pointer#[0-9]*.axis(' "$out/zenity.log" | sed 's/^/scroll events sent to the application: /' | tee -a "$out/result.txt"
grep 'wl_pointer#[0-9]*.axis(' "$out/zenity.log" | sed 's/.*axis(//' | head -12
