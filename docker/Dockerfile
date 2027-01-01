# Build and headless-test image for Win31DE.
# Debian trixie ships Qt 6.8, which satisfies the project's Qt >= 6.5 requirement.
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake ninja-build pkg-config \
        qt6-base-dev qt6-base-private-dev qt6-declarative-dev qt6-declarative-dev-tools \
        qt6-wayland qt6-wayland-dev \
        libxkbcommon-dev libgl-dev libegl-dev libwayland-dev \
        qml6-module-qtqml qml6-module-qtqml-models qml6-module-qtqml-workerscript \
        qml6-module-qtquick qml6-module-qtquick-window qml6-module-qtwayland-compositor \
        xvfb xauth xdotool imagemagick libgl1-mesa-dri x11-utils \
        fontconfig fonts-liberation fonts-wine \
    && rm -rf /var/lib/apt/lists/*


# Runtime pieces used when testing: XWayland with a few X11 clients, a native
# Wayland terminal, icon themes, and the xcb headers the X11 bridge builds on.
RUN apt-get update && apt-get install -y --no-install-recommends \
        xwayland x11-apps xterm foot \
        adwaita-icon-theme hicolor-icon-theme \
        libxcb1-dev libxcb-composite0-dev libxcb-xfixes0-dev \
    && rm -rf /var/lib/apt/lists/*


# GTK programs for checking title bars: plain windows (which can leave the
# title bar to the desktop) and header-bar windows (which always draw their own).
RUN apt-get update && apt-get install -y --no-install-recommends \
        gtk-3-examples gtk-4-examples zenity dbus-x11 \
    && rm -rf /var/lib/apt/lists/*

# Input through the login seat: libseat with libinput, the extra libraries
# Qt's own libinput classes link against, and for testing a seat daemon,
# udev and a way to make virtual keyboards and mice.
RUN apt-get update && apt-get install -y --no-install-recommends \
        libseat-dev libinput-dev libudev-dev libmtdev-dev libts-dev libdrm-dev \
        seatd udev python3-evdev libinput-tools \
    && rm -rf /var/lib/apt/lists/*

# NetworkManager, for checking the Network window against the real nmcli.
RUN apt-get update && apt-get install -y --no-install-recommends \
        network-manager iproute2 \
    && rm -rf /var/lib/apt/lists/*

# Icons drawn from SVG files, the mouse wheel for X11 programs, and the Drives
# window: Qt's SVG and D-Bus libraries, the X test extension, and for testing
# a private message bus with a stand-in for the disk service.
RUN apt-get update && apt-get install -y --no-install-recommends \
        qt6-svg-dev libxcb-xtest0-dev \
        dbus-daemon python3-dbus python3-gi \
    && rm -rf /var/lib/apt/lists/*

# Firefox, for checking a program that draws into a sub-surface of its own
# window: typing into it, and dragging it by its own title bar.
RUN apt-get update && apt-get install -y --no-install-recommends \
        firefox-esr \
    && rm -rf /var/lib/apt/lists/*

# The two password stores the Keychain window can use, GNOME Keyring and
# KDE Wallet, with libsecret's command-line tool to play the part of a
# program that saves a password, and libgcrypt for the encrypted session.
RUN apt-get update && apt-get install -y --no-install-recommends \
        gnome-keyring kwallet6 libqca-qt6-plugins libsecret-tools libgcrypt20-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
