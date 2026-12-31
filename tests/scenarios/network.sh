# Network window, against a stand-in for nmcli (tests/fake-nmcli). Run with
#   WIN31DE_NMCLI=/src/tests/fake-nmcli/nmcli
# The stand-in's password for every protected network is "secret123".
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
shot 01-starts-as-icon
xdotool mousemove 37 712 click --repeat 2 --delay 80 1; sleep 1; shot 02-opened

# A saved connection that cannot come up reports why.
click 250 207; click 538 197 2; shot 03-vpn-error
xdotool key Return; sleep 0.3

# A protected network asks for its password; a wrong one is reported.
click 250 314; click 538 318; shot 04-password-asked
xdotool type nope; xdotool key Return; sleep 2.5; shot 05-wrong-password
xdotool key Return; sleep 0.3
click 538 318; xdotool type secret123; shot 06-password-typed
xdotool key Return; sleep 3; shot 07-joined-home-wifi

# An open network joins at once; an enterprise one is declined.
click 250 327; click 538 318 3; shot 08-joined-open-network
click 250 340; click 538 318; shot 09-enterprise-declined
xdotool key Return; sleep 0.3

# A hidden network: name, kind of protection, password.
click 538 345; shot 10-hidden-dialog
xdotool type Basement; xdotool key Tab Tab; xdotool type secret123; shot 11-hidden-filled
xdotool key Return; sleep 3; shot 12-joined-hidden
click 538 345; xdotool type Nowhere; xdotool key Tab Tab; xdotool type secret123; xdotool key Return; sleep 3
shot 13-hidden-not-found
xdotool key Return; sleep 0.3

# A saved wireless connection is joined from the Connections list, then left.
click 250 220; shot 14-saved-connection-selected
click 538 197 2; shot 15-joined-from-saved
click 538 197 2; shot 15b-disconnected

# The wireless card off and on.
click 168 275 2; shot 16-wireless-off
click 168 275 2; shot 17-wireless-on

# Keyboard: Alt+N to the networks, down two, Alt+T to join (asks password).
xdotool key alt+n; xdotool key Down Down; xdotool key alt+t; sleep 0.5; shot 18-keyboard-join
xdotool key Escape; sleep 0.3

# Closing leaves the icon; so does the system menu's Close.
click 538 224; shot 19-closed-to-icon
xdotool mousemove 37 712 click --repeat 2 --delay 80 1; sleep 1
xdotool key alt+F4; sleep 0.5; shot 20-alt-f4-to-icon
xdotool mousemove 37 712 click 1; sleep 0.5; shot 21-icon-menu
xdotool key Escape
