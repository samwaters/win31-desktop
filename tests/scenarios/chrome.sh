# Title bars: a program that can leave its title bar to the desktop gets the
# Windows 3.1 frame; one that always draws its own gets only the sizing
# border, so no window ever shows two title bars. Wayland first, then X11.
# The header-bar test programs are wide: run with SCREEN=1600x1000.
gtk() {
    env -u DISPLAY WAYLAND_DISPLAY=win31de-0 GDK_BACKEND=wayland GTK_A11Y=none NO_AT_BRIDGE=1 \
        GSETTINGS_BACKEND=memory "$@" >>"$out/clients.log" 2>&1 &
}
close_active() { xdotool key alt+F4; sleep 0.8; }
drag() {    # from-x from-y to-x to-y, in steps as a hand would
    xdotool mousemove $1 $2; sleep 0.2; xdotool mousedown 1; sleep 0.2
    for step in 1 2 3 4 5 6 7 8; do
        xdotool mousemove $(( $1 + ($3 - $1) * step / 8 )) $(( $2 + ($4 - $2) * step / 8 )); sleep 0.1
    done
    xdotool mouseup 1; sleep 0.5
}
double_click() { xdotool mousemove $1 $2; sleep 0.2; xdotool click --repeat 2 --delay 80 1; sleep 1; }

gtk gtk3-demo-application;  sleep 3; shot 01-gtk3-plain
close_active

# A header-bar window is sized by the desktop's border, maximized and
# minimized by its own buttons, and moved by its own bar. The system menu
# is still there from the keyboard.
gtk gtk3-widget-factory;    sleep 3; shot 02-gtk3-header-bar
drag 1567 835 1587 875;              shot 03-sized-by-border
double_click 400 126;                shot 04-maximized
double_click 400 30;                 shot 05-restored
xdotool mousemove 1482 126 click 1; sleep 1; shot 06-minimized
double_click 113 952;                 shot 07-restored-from-icon
xdotool key alt+space; sleep 0.5;    shot 08-system-menu
xdotool key Escape; sleep 0.3
drag 400 126 340 176;                shot 09-moved-by-header-bar
close_active

gtk gtk4-widget-factory;    sleep 4; shot 10-gtk4-header-bar
close_active
gtk zenity --info --text="A message from zenity"; sleep 3; shot 11-zenity
close_active

xdisplay=$(ls /tmp/.X11-unix | grep -v X99 | head -1 | sed 's/^X/:/')
x11() {
    env DISPLAY=$xdisplay WAYLAND_DISPLAY= GDK_BACKEND=x11 GTK_A11Y=none NO_AT_BRIDGE=1 \
        GSETTINGS_BACKEND=memory "$@" >>"$out/clients.log" 2>&1 &
}
x11 gtk3-demo-application;  sleep 3; shot 12-x11-gtk3-plain
close_active
# An X11 program asks the desktop to move the window when its bar is dragged.
x11 gtk3-widget-factory;    sleep 3; shot 13-x11-gtk3-header-bar
drag 430 210 380 150;                shot 14-x11-moved-by-header-bar
double_click 380 150;                shot 15-x11-maximized
double_click 380 30;                 shot 16-x11-restored
close_active
shot 17-all-closed
