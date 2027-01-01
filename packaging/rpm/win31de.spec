# Built by scripts/build-rpm.sh from the project folder as it is, without a
# source archive (rpmbuild --build-in-place). It passes:
#   pkg_version  the version of the package
#
# The same file serves Fedora and openSUSE, which name their packages
# differently; each builds its own package from it.

# Without a source archive there is nothing to make a debugsource package from.
%global debug_package %{nil}

Name:           win31de
Version:        %{pkg_version}
%if 0%{?suse_version}
Release:        1.opensuse
%else
Release:        1%{?dist}
%endif
Summary:        Windows 3.1 style desktop for Wayland
# The two bitmap fonts built into the program are from Wine, under the LGPL
# (see assets/fonts/README.md).
License:        (GPL-2.0-only OR GPL-3.0-only) AND LGPL-2.1-or-later

BuildRequires:  cmake
BuildRequires:  gcc-c++
BuildRequires:  make
BuildRequires:  cmake(Qt6Core)
BuildRequires:  cmake(Qt6DBus)
BuildRequires:  cmake(Qt6Gui)
BuildRequires:  cmake(Qt6GuiPrivate)
BuildRequires:  cmake(Qt6InputSupportPrivate)
BuildRequires:  cmake(Qt6Qml)
BuildRequires:  cmake(Qt6Quick)
BuildRequires:  cmake(Qt6Svg)
BuildRequires:  cmake(Qt6WaylandCompositor)
BuildRequires:  cmake(Qt6WaylandScannerTools)
BuildRequires:  cmake(Qt6Widgets)
BuildRequires:  pkgconfig(libdrm)
BuildRequires:  pkgconfig(libgcrypt)
BuildRequires:  pkgconfig(libinput)
BuildRequires:  pkgconfig(libseat)
BuildRequires:  pkgconfig(libudev)
BuildRequires:  pkgconfig(mtdev)
BuildRequires:  pkgconfig(wayland-server)
BuildRequires:  pkgconfig(xcb)
BuildRequires:  pkgconfig(xcb-composite)
BuildRequires:  pkgconfig(xcb-xtest)
BuildRequires:  pkgconfig(xkbcommon)
%if !0%{?suse_version}
# Fedora's Qt is built with touch screen support through tslib, which
# everything linking to Qt's input classes then needs as well.
BuildRequires:  pkgconfig(tslib)
%endif

# The libraries the desktop links to are found by rpm itself. These are the
# QML modules it imports and the programs it starts, which rpm cannot see.
%if 0%{?suse_version}
Requires:       qt6-declarative-imports
Requires:       qt6-wayland-imports
Requires:       xwayland
Recommends:     NetworkManager
Recommends:     dbus-1-daemon
Recommends:     (gnome-keyring or kwalletd6)
%else
Requires:       qt6-qtdeclarative
Requires:       qt6-qtwayland
Requires:       xorg-x11-server-Xwayland
Recommends:     NetworkManager
Recommends:     dbus-daemon
Recommends:     (gnome-keyring or kf6-kwallet)
%endif
Recommends:     fontconfig
Recommends:     udisks2

%description
A desktop environment that looks and behaves like Windows 3.1: Program
Manager with its groups, the original window frames, menus and dialogs, Task
List, Control Panel, and Network, Drives and Keychain windows. It is a Wayland compositor built on
Qt 6, and runs X11 programs through Xwayland.

After installing, choose "Win31DE" from the session list of the display
manager, or run win31de-session from a text console.

The desktop uses a private part of Qt, so this package has to be rebuilt when
the Qt of the system changes.

%build
%cmake -DWIN31DE_VERSION=%{version}
%cmake_build

%install
%cmake_install
# With no debuginfo package made, openSUSE leaves the programs unstripped.
strip --strip-unneeded %{buildroot}%{_bindir}/win31de-compositor %{buildroot}%{_bindir}/win31de-demo-client

%check
# The program starts and knows its version.
QT_QPA_PLATFORM=offscreen %{buildroot}%{_bindir}/win31de-compositor --version

%files
%doc README.md CHANGELOG.md
%license COPYING debian/copyright
%{_bindir}/win31de-compositor
%{_bindir}/win31de-demo-client
%{_bindir}/win31de-session
%{_datadir}/wayland-sessions/win31de.desktop
