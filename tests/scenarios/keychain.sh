# Keychain window, against the real password stores. Run with SESSION_BUS=1
# and KEYCHAIN_STORE=gnome (GNOME Keyring, the default) or kde (KDE Wallet).
# What another program sees of the keychain is written to checks.log.
store=${KEYCHAIN_STORE:-gnome}
click() { xdotool mousemove "$1" "$2" click 1; sleep "${3:-0.4}"; }
keys() { xdotool key "$@"; sleep 0.4; }
text() { xdotool type --delay 30 "$1"; sleep 0.3; }
# A program that keeps its password in the store.
saved() { env -u DISPLAY secret-tool "$@"; }
check() { echo "$1: $2" >>"$out/checks.log"; }
open_keychain() { xdotool mousemove 187 712 click --repeat 2 --delay 80 1; sleep 1.5; }

# It starts as an icon; the first time it is opened it asks which store.
shot 01-starts-as-icon
open_keychain; shot 02-choose-store
if [ "$store" = kde ]; then keys alt+k; fi
shot 03-store-picked
keys Return; sleep 4; shot 04-new-keychain-asked

# The store has no keychain yet: one is made with a password typed here.
text keypass1; keys Tab; text keypass1; shot 05-password-typed
keys Return; sleep 3; shot 06-empty-keychain
check "store running" "$(ps -eo comm | grep -E 'gnome-keyring|kwalletd|ksecretd' | sort -u | tr '\n' ' ')"

# A password is added here, and another by a program; both are listed.
keys alt+n; text Mail; keys Tab; text sam; keys Tab; text mail.example.org; keys Tab; text hunter2
shot 07-new-password
keys Return; sleep 2; shot 08-added
check "program reads the one added here" "$(saved lookup account sam service mail.example.org 2>&1)"
printf wifipass | saved store --label="Home WiFi" service wifi ssid HomeWiFi
check "program saves one" "exit $?"
sleep 6; shot 09-saved-by-a-program

# Show and Hide; selecting another password hides the one on show.
keys alt+p End; keys alt+s; sleep 1; shot 10-shown
keys alt+p Home; shot 11-other-selected-hidden
keys Return; sleep 1; shot 12-shown-with-enter
keys alt+h; shot 13-hidden-again

# Edit changes the name and the password; the program gets the new one.
keys alt+e; text "Home network"; keys Tab; text newwifipass; shot 14-edit
keys Return; sleep 2; shot 15-edited
check "program reads the edited one" "$(saved lookup service wifi ssid HomeWiFi 2>&1)"

# Delete asks first.
keys alt+p End; keys alt+d; shot 16-delete-asked
keys y; sleep 2; shot 17-deleted
check "program looks for the deleted one" "$(saved lookup account sam service mail.example.org 2>&1 || echo "not found")"

# Lock, a wrong password, the right one.
keys alt+l; sleep 2; shot 18-locked
keys alt+u; text wrong; keys Return; sleep 3; shot 19-wrong-password
keys Return; sleep 0.6; shot 20-asked-again
text keypass1; keys Return; sleep 3; shot 21-unlocked

# The keychain's own password. GNOME Keyring takes the old and the new one
# from here; KDE Wallet asks in its own box.
keys alt+k; sleep 2
if [ "$store" = kde ]; then
    shot 22-wallet-asks-itself
    text keypass2; keys Tab; text keypass2; keys Return; sleep 3
    keys alt+l; sleep 2; keys alt+u; text keypass1; keys Return; sleep 3; shot 23-old-key-refused
    keys Return; sleep 0.6; text keypass2; keys Return; sleep 3; shot 24-new-key-works
else
    text keypass1; keys Tab; text keypass2; keys Tab; text keypass2; shot 22-change-key
    keys Return; sleep 3
    keys alt+l; sleep 2; keys alt+u; text keypass1; keys Return; sleep 3; shot 23-old-key-refused
    keys Return; sleep 0.6; text keypass2; keys Return; sleep 3; shot 24-new-key-works
fi

# Close and Alt+F4 both put it back as an icon.
click 618 232 1; shot 25-closed-to-icon
open_keychain; keys alt+F4; sleep 1; shot 26-alt-f4-to-icon

# After a restart the store that was picked is started with the desktop,
# before the window is opened, and the keychain is locked again.
check "settings" "$(grep -A2 Keychain "$HOME/.config/win31de/win31de.ini" | tr '\n' ' ')"
kill $compositor; sleep 2
check "store after the desktop ended" "$(ps -eo comm | grep -E 'gnome-keyring|kwalletd|ksecretd' | sort -u | tr '\n' ' ')"
QT_QPA_PLATFORM=xcb "$WIN31DE_BUILD/win31de-compositor" --size "${SCREEN:-1024x768}" $WIN31DE_OPTIONS >"$out/compositor2.log" 2>&1 &
second=$!
sleep 5
check "store after the restart" "$(ps -eo comm | grep -E 'gnome-keyring|kwalletd|ksecretd' | sort -u | tr '\n' ' ')"
shot 27-restarted
open_keychain; sleep 1; shot 28-asks-to-unlock
text keypass2; keys Return; sleep 3; shot 29-unlocked-after-restart

# Another program asking for a password while the keychain is locked gets
# the store's own question, on this desktop.
keys alt+l; sleep 2
saved lookup service wifi ssid HomeWiFi >"$out/asked-while-locked.txt" 2>&1 &
asker=$!
sleep 5; shot 30-store-asks-for-a-program
text keypass2; keys Return; sleep 3; shot 31-program-answered
kill $asker 2>/dev/null || true
check "program that asked while it was locked" "$(cat "$out/asked-while-locked.txt")"

# Picking the other store while this one runs: it is the one in use until
# Windows is started again, and the window says so.
xdotool mousemove 400 80 click 1; sleep 0.5
keys alt+t
if [ "$store" = kde ]; then keys alt+g; else keys alt+k; fi
keys Return; sleep 2; shot 32-other-store-next-time
keys Return
check "settings after picking the other" "$(grep -A2 Keychain "$HOME/.config/win31de/win31de.ini" | tr '\n' ' ')"
kill $second
