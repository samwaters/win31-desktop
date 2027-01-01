# Firefox draws its page into a sub-surface of its own window. Typing must
# reach it after a click on the page or on the address bar, and dragging it
# by its own title bar must keep the window under the pointer.
profile=/tmp/win31de-firefox
mkdir -p $profile
cat > $profile/user.js <<PREFS
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("browser.aboutwelcome.enabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("browser.tabs.inTitlebar", ${FIREFOX_TITLEBAR:-0});
user_pref("toolkit.telemetry.reportingpolicy.firstRun", false);
user_pref("browser.sessionstore.resume_from_crash", false);
user_pref("termsofuse.bypassNotification", true);
user_pref("browser.startup.page", 0);
PREFS
page='data:text/html,<body style="margin:0"><textarea autofocus style="width:100%;height:300px;font:24px monospace"></textarea>'
env -u DISPLAY WAYLAND_DISPLAY=win31de-0 MOZ_ENABLE_WAYLAND=1 MOZ_DISABLE_CONTENT_SANDBOX=1 GTK_A11Y=none NO_AT_BRIDGE=1 \
    ${FIREFOX_DEBUG:+WAYLAND_DEBUG=1} ${FIREFOX_LOG:+MOZ_LOG=$FIREFOX_LOG} \
    firefox-esr --no-remote --profile $profile --width 700 --height 500 "$page" >>"$out/clients.log" 2>&1 &
sleep ${FIREFOX_WAIT:-14}
shot 01-started
drag() {    # from-x from-y to-x to-y, in steps as a hand would
    xdotool mousemove $1 $2; sleep 0.2; xdotool mousedown 1; sleep 0.2
    for step in 1 2 3 4 5 6 7 8; do
        xdotool mousemove $(( $1 + ($3 - $1) * step / 8 )) $(( $2 + ($4 - $2) * step / 8 )); sleep 0.1
    done
    xdotool mouseup 1; sleep 0.5
}

# Without a title bar from the desktop, everything in the window is that much higher.
if [ "${FIREFOX_TITLEBAR:-0}" = 1 ]; then bar=140; tabs=98; else bar=158; tabs=116; fi

# The address bar.
xdotool mousemove 520 $bar click 1; sleep 0.5
xdotool type --delay 40 "about:license"; sleep 0.8
shot 02-typed-into-address-bar
xdotool key Return; sleep 3
shot 03-page-loaded
# Away to Program Manager and back again.
xdotool mousemove 300 50 click 1; sleep 0.6
shot 04-program-manager-in-front
xdotool mousemove 800 400 click 1; sleep 0.6
xdotool key ctrl+l; sleep 0.4
xdotool type --delay 40 "typed after coming back"; sleep 0.8
shot 05-typed-after-switching-back
xdotool key Escape; sleep 0.3

# Dragged by its own bar, where it has one, the window goes as far as the
# pointer does: here 150 to the right and 100 down, then back again.
if [ "${FIREFOX_TITLEBAR:-0}" = 1 ]; then
    drag 600 $tabs 750 $((tabs + 100)); shot 06-dragged-by-own-bar
    drag 750 $((tabs + 100)) 600 $tabs; shot 07-dragged-back
fi
