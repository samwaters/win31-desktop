# Network window as it opens, for runs with FAKE_NM_MODE=nowifi (no wireless
# card) or FAKE_NM_MODE=stopped (NetworkManager not running).
xdotool mousemove 37 712 click --repeat 2 --delay 80 1; sleep 1; shot 01-opened
