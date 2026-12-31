#!/bin/sh
# Plays the Network window against a real NetworkManager. Runs as root in a
# privileged container: it starts the system bus, udev and NetworkManager,
# makes a pair of linked network interfaces to stand for a cable, and saves a
# connection ("Test wired") for one end. There is no wireless card here; the
# wireless parts are covered by tests/scenarios/network.sh.
#
# Usage: network-session.sh BUILD_DIR OUTPUT_DIR
set -eu
mkdir -p /run/dbus
dbus-daemon --system --fork
/lib/systemd/systemd-udevd --daemon
udevadm trigger
udevadm settle
ip link add veth-a type veth peer name veth-b
ip addr add 10.99.0.1/24 dev veth-b
ip link set veth-b up
udevadm settle
NetworkManager --no-daemon >/tmp/NetworkManager.log 2>&1 &
sleep 4
nmcli device set veth-a managed yes
nmcli connection add type ethernet con-name 'Test wired' ifname veth-a ipv4.method manual \
    ipv4.addresses 10.99.0.2/24 ipv4.gateway 10.99.0.1 ipv6.method disabled connection.autoconnect no >/dev/null
exec sh scripts/headless-session.sh "$1" "$2" tests/scenarios/network-real.sh
