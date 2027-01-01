# Win31DE

Win31DE is a Linux desktop environment that looks and behaves like Windows 3.1.
It is a Wayland compositor written with Qt 6 (QML and C++): Program Manager is
the shell, and every application window gets a Windows 3.1 frame.

The Windows 3.1 source tree was used as reference material only, for metrics,
colours, strings and behaviour. No Microsoft code, bitmaps or fonts are in this
repository; the glyphs, icons and pointers are redrawn, and the fonts come from
Wine (see `assets/fonts/README.md`).

## What it does

- **Window frames.** Sizing border with corner notches, system-menu box, title
  bar, minimize and maximize/restore buttons, in the default Windows 3.1
  colours and the System font, for Wayland (xdg-shell) and X11 (XWayland)
  programs alike.
- **Window management.** Move and resize with the mouse or from the system
  menu with the keyboard, maximize and restore, and minimize to icons that
  park along the bottom of the desktop.
- **Keys.** Alt+Tab (with the name box), Alt+Esc, Alt+F4, Alt+Space for the
  system menu, Ctrl+Esc for the Task List.
- **Menus by keyboard.** Every menu and dialog control has an underlined
  letter. Alt with the letter opens a menu; Alt or F10 on its own highlights
  the menu bar and waits for a letter or an arrow key. Inside a menu the
  letter alone picks an item, Esc steps back one level, and Alt leaves. In a
  dialog, Alt with the letter moves to a control, and the letter alone is
  enough while a button or box has the focus.
- **Pointer.** The arrow, I-beam, hourglass, sizing and move pointers are
  drawn by the desktop itself in the Windows 3.1 shapes, so they do not depend
  on the graphics driver. The same pictures are offered to applications as a
  cursor theme (`XCURSOR_THEME=Win31DE`).
- **Display size.** On screens with small pixels the whole desktop is
  magnified by a whole number, keeping the original pixel look; Wayland
  applications draw sharply at that size.
- **One title bar per window.** Programs are asked to leave the title bar to
  the desktop, through both the xdg-decoration protocol (Qt, KDE and most
  other toolkits) and the KDE server-decoration protocol (GTK), and on X11
  as any window manager does. A program that always draws its own (GNOME
  header-bar programs, browsers and Electron programs with their own tab
  strip) gets only the sizing border around it: it is moved, maximized and
  minimized with its own controls, sized by the border, and still has the
  system menu on Alt+Space.
- **Task List.** Also opened by double-clicking the desktop: Switch To, End
  Task, Cascade, Tile and Arrange Icons.
- **Program Manager.** Group windows inside the Program Manager window that
  can be moved, resized, scrolled, maximized and minimized to group icons;
  program items with a description, command line, working directory, icon and
  Run Minimized; drag and drop between groups (Ctrl copies).
  - File: New, Open, Move, Copy, Delete, Properties, Run (with Browse) and
    Exit Windows.
  - Options: Auto Arrange, Minimize on Use, Save Settings on Exit.
  - Window: Cascade, Tile, Arrange Icons and the group list.
  - The StartUp group is run when the session starts.
- **Linux integration.** "Set Up Applications" in the Main group (and the
  Browse dialog's installed-applications list) reads the system's `.desktop`
  files and sorts the programs into groups by their category: Main (terminals,
  file managers, settings and system tools), Accessories, Games, Development,
  Education, Graphics, Internet, Multimedia, Office and Science, with
  Applications for whatever fits nowhere else. A group is only made when
  something goes in it. Each program is shown with its own icon, looked up in
  every installed icon theme (PNG, SVG or XPM); see "Icons" below. Programs
  that ask for a terminal are started in one. Exit Windows ends the session
  and, where systemd allows it, can shut down or restart the computer.
- **Mouse wheel.** The wheel, and two-finger scrolling on a touchpad, scroll
  Wayland and X11 programs and the desktop's own lists and group windows.
  Programs are given the exact amount, so fingers on a touchpad scroll
  smoothly rather than a notch at a time. A window only gets the wheel and
  clicks, and only sees the pointer, where it is not covered by another
  window.
- **Network.** A "Network" icon sits at the bottom of the desktop from the
  start. Opened, it shows what the machine is connected to (connection,
  device, address and gateway) and the saved connections, each of which can
  be connected or disconnected. With a wireless card it also lists the
  networks in range with their strength and protection, joins one (asking
  for its password when it needs one), joins a hidden network by name, looks
  again on Rescan, and turns the card off and on. Closing it puts it back to
  an icon. It works through NetworkManager; see "Network" below.
- **Drives.** A "Drives" icon sits next to it. Opened, it lists the removable
  drives that are plugged in (USB sticks and disks, memory cards, discs) with
  their size and whether they are mounted, and for a mounted one how much is
  used and free. Mount and Unmount work on the selected drive. A drive that
  is plugged in simply appears in the list: nothing is mounted by itself and
  nothing pops up. Closing it puts it back to an icon. It works through
  UDisks; see "Drives" below.
- **Keychain.** A "Keychain" icon sits next to Drives. It shows the
  passwords saved in the password store (GNOME Keyring or KDE Wallet,
  whichever is picked the first time it is opened) and adds, shows, changes
  and deletes them, locks and unlocks the keychain and changes its
  password. Closing it puts it back to an icon. Programs that save
  passwords use the same store. See "Keychain" below.
- **Control Panel.** An item in the Main group opens Control Panel, a window
  of its own with the Color, Fonts, Mouse, Desktop, Keyboard, Date/Time and
  Cursors items, each a dialog laid out and worded as the original was. See
  "Control Panel" below for what each one changes on a Linux system.
- **Controls.** Push buttons, check boxes, radio buttons, edit fields, list
  boxes, combo boxes, scroll bars, menus and dialog boxes drawn as in Windows
  3.1, laid out in dialog units like the originals.

Program Manager's groups, items and layout are kept in
`~/.config/win31de/progman.json`.

## Building

Requirements: CMake 3.21+, a C and C++17 compiler, Qt 6.5 or newer (Core, DBus, Gui,
Qml, Quick, Svg, Widgets, Wayland Compositor, and the private headers of Qt
Base), `wayland-server`, `xcb`, `xcb-composite`, `xcb-xtest`, `libgcrypt` for the
Keychain, and for the login session's
keyboard and mouse `libseat`, `libinput`, `libudev` and `libdrm`. On Debian
or Ubuntu:

```sh
sudo apt install build-essential cmake ninja-build pkg-config \
    qt6-base-dev qt6-declarative-dev qt6-svg-dev qt6-wayland-dev libwayland-dev \
    libxkbcommon-dev libxcb1-dev libxcb-composite0-dev libxcb-xtest0-dev \
    qt6-base-private-dev libseat-dev libinput-dev libudev-dev libdrm-dev \
    libmtdev-dev libts-dev libgcrypt20-dev \
    qml6-module-qtquick qml6-module-qtquick-window qml6-module-qtwayland-compositor \
    qt6-wayland xwayland
```

```sh
cmake -S . -B build -G Ninja
```

```sh
cmake --build build
```

On a machine without Qt (macOS, for example), build in the container instead.
The first run builds the image from `docker/Dockerfile`; the result is in
`build-docker/`.

```sh
sh scripts/docker-build.sh
```

## Packages

Packages for Debian, Ubuntu, Fedora and openSUSE are built by three scripts.
Each has to run on the system it builds for, most easily in a container:

```sh
docker run --rm -v "$PWD:/src" -w /src debian:stable sh scripts/build-deb.sh --deps
```

```sh
docker run --rm -v "$PWD:/src" -w /src fedora:latest sh scripts/build-rpm.sh --deps
```

```sh
docker run --rm -v "$PWD:/src" -w /src opensuse/tumbleweed sh scripts/build-rpm.sh --deps
```

- `scripts/build-deb.sh` builds `dist/win31de_<version>_<system>_<architecture>.deb`
  (`debian13`, `ubuntu26.04`, …) from the files in `debian/`.
- `scripts/build-rpm.sh` builds `dist/win31de-<version>-1.<system>.<architecture>.rpm`
  (`fc45`, `opensuse`, …) from `packaging/rpm/win31de.spec`.
- `--deps` first installs what the build needs, so it wants root and a
  throwaway system. Without it the build tools must already be there.
- The version is the argument after the options, or else the latest `v*` git
  tag, or else the one in `CMakeLists.txt`.
- `scripts/check-install.sh debian:stable fedora:latest …` asks each system's
  package manager whether the package in `dist/` could be installed there,
  without installing it.

The desktop uses a private part of Qt, so a package only installs on the
release it was built on and has to be rebuilt when that release's Qt changes.

### Releases

`.github/workflows/packages.yml` builds all four packages on every push to
`main` and every pull request, and keeps them as downloads on the run. Pushing
a tag publishes them as a GitHub release, with that version's section of
`CHANGELOG.md` as the notes:

```sh
git tag v1.07
```

```sh
git push origin v1.07
```

## Running

Inside an existing Wayland or X11 session the desktop opens in a window:

```sh
./build/win31de-compositor --size 1024x768
```

Options: `--size WxH`, `--fullscreen`, `--scale N`, `--no-xwayland`, and
`--gallery`, which opens a dialog showing every control (for visual checks).

Programs started from Program Manager or the Run dialog connect to it
automatically. To start one from another terminal:

```sh
WAYLAND_DISPLAY=win31de-0 QT_QPA_PLATFORM=wayland ./build/win31de-demo-client
```

### As a login session

```sh
sudo cmake --install build --prefix /usr
```

This installs `win31de-compositor`, the `win31de-session` start script and
`/usr/share/wayland-sessions/win31de.desktop`, so "Win31DE" appears in the
display manager's session list. `win31de-session` also works from a text
console. With no display server to run inside, it draws straight to the screen
through Qt's `eglfs` KMS backend.

#### Keyboard and mouse

In the login session the keyboard, mouse and touch screen are opened through
the login seat (`libseat`), not by the desktop itself. The seat hands the
devices to whichever session is in front and takes them back when the user
switches away, so the user does **not** need to be in the `input` group, and
should not be: membership lets any program of theirs read every keystroke on
the machine, in any session.

- On a systemd machine the seat is logind, and nothing has to be set up: the
  session a display manager or a console login starts is enough.
- Without systemd, run [seatd](https://sr.ht/~kennylevinsen/seatd/) and give
  the user access to it (usually the `seat` group).
- Ctrl+Alt+F1 … F12 switch to another virtual terminal. The seat looks after
  the terminal once the desktop has joined it, so the desktop passes these
  keys on itself.
- If no seat can be joined, the desktop says so in its log and falls back to
  opening the devices directly, which only works with the `input` group.
- `WIN31DE_SEAT_INPUT=0` turns all of this off; `WIN31DE_SEAT_DEBUG=1` adds
  the seat library's own messages to the log.

The translation of device events into key presses and pointer movement is
Qt's own, taken from a private part of Qt, so the desktop has to be rebuilt
after Qt itself is updated.

### Network

The Network window drives NetworkManager through its command-line client,
`nmcli`, so both must be installed and NetworkManager must be running (on
Debian or Ubuntu, the `network-manager` package). Without them the window
says so and offers nothing else.

- Passwords are handed to `nmcli` on its standard input, never on its command
  line, where other users of the machine could read them. NetworkManager
  stores them with the connection, as it does for any other front end.
- Joining a network for the first time saves a connection named after it. If
  the attempt fails, that connection is removed again.
- Networks that want a user name as well as a password (802.1X, "Enterprise"
  in the list) cannot be set up here. A connection made for one with another
  tool appears under Connections and can be used from there, as can VPN and
  mobile connections.
- Changing connections needs NetworkManager's permission, which an ordinary
  local login session has by default. There is no window for typing an
  administrator password, so where the system insists on one, the request
  fails with NetworkManager's message.
- `WIN31DE_NMCLI` names a different `nmcli` program.

### Drives

The Drives window talks to UDisks (the `udisks2` package, which most desktop
systems already have) over the system D-Bus. Without it the window says so
and lists nothing.

- It lists what UDisks calls removable: drives on USB, FireWire or a card
  slot, and drives whose medium can be taken out. Internal disks are left
  out, as are empty card readers. A drive with several partitions has one
  line for each.
- Mounting is UDisks' own: the drive appears below `/run/media/USER` (or
  `/media/USER`), with the name of its label. The place is shown in the
  window; there is no File Manager to open it with.
- UDisks, through polkit, decides who may mount. An ordinary local login
  session may mount removable drives by default, so no extra group and no
  root are needed. There is no window for typing an administrator password,
  so where the system insists on one, the request is refused and the window
  says so.
- Unmount waits until everything has been written. A drive that is still in
  use (a program has a file open on it, or a terminal is in one of its
  directories) is not unmounted, and the window says why.
- Encrypted drives are listed but cannot be unlocked here, and a drive with
  no file system cannot be formatted here.
- Nothing is mounted when a drive is plugged in and nothing is announced. The
  desktop only listens for changes while the window is open; opening it
  reads the list afresh.
- `WIN31DE_UDISKS_BUS` gives the address of another D-Bus to find UDisks on,
  for testing.

### Keychain

The desktop keeps no passwords itself. The Keychain window is a front end to
one of two existing password stores, **GNOME Keyring** or **KDE Wallet**.
Both speak the freedesktop Secret Service standard on the session D-Bus, so
programs that save passwords (browsers, mail programs, git, anything that
uses `libsecret`) find the store without knowing which one it is.

- **Choosing.** The first time Keychain is opened it asks which store to
  use; a store that is not installed is greyed. The choice is kept in
  `win31de.ini` (`[Keychain] Provider=gnome` or `kde`) and can be changed
  with the Store button. Install `gnome-keyring`, or `kwallet6` (called
  `kf6-kwallet` or `kwalletd6` on other systems), to have one to choose.
- **Starting.** The chosen store is started with the desktop, before the
  window is ever opened, and ends with it, so a keychain that was unlocked
  does not stay open after logging out. If another store is already running
  when the desktop starts (a login manager may start GNOME Keyring itself),
  that one is used and the window says so.
- **The keychain's password.** A new keychain is made, unlocked and (with
  GNOME Keyring) given another password in the desktop's own dialogs. With
  the login password as the keychain's password, the store's login module
  (`libpam-gnome-keyring` or `libpam-kwallet5`, where the login manager
  uses it) opens the keychain at login. KDE Wallet changes a wallet's
  password in its own dialog, and either store shows its own dialog when
  another program asks for a password while the keychain is locked; those
  appear in a Windows 3.1 frame, with the store's own contents.
- **Saved passwords.** The list shows each password's name and when it
  last changed; the box below shows what the program that saved it recorded
  about it. Show reveals the selected password until something else is
  selected, the keychain is locked or the window is put away. New adds one
  with a name, a user name and what it is used for; Edit changes the name
  and the password; Delete asks first.
- **How passwords travel.** Between the desktop and the store they cross
  the session bus encrypted with a key agreed for the session, where the
  store can do that (KDE Wallet needs its `qca` OpenSSL plugin for it),
  and otherwise as every Secret Service program sends them. They are never
  put on a command line or written to a file by the desktop. KDE Wallet is
  unlocked the way its login module does it, with a salted hash of the
  password, not the password.
- **Wireless passwords are not in it.** NetworkManager keeps those itself;
  the Network window does not use the keychain.

### Icons

Program icons are looked up by name the way the freedesktop icon theme rules
describe, in `~/.icons`, `~/.local/share/icons`, `/usr/share/icons` and
`/usr/share/pixmaps`. The theme chosen in the GTK, Xfce or KDE settings is
tried first, then `hicolor`, then every other installed theme, so an icon
that exists anywhere on the system is found. `WIN31DE_ICON_THEME` names the
theme to try first. Icons are drawn at 32 pixels from the nearest size the
theme has; SVG icons are drawn by the desktop itself and need no Qt plugin.
A program whose icon cannot be found keeps the generic program picture.

### Control Panel

Control Panel's settings are kept in `~/.config/win31de/win31de.ini`, in
sections named as the original named them in `WIN.INI` and `CONTROL.INI`
(`[Colors]`, `[Desktop]`, `[Windows]`, `[Patterns]`, `[TrueType]` and so on).
Help is shown in each dialog but is not available.

- **Color.** The colour schemes of the original (Windows Default and the
  others, by their original names and values), the sample window that can be
  clicked to pick a screen element, the palette of 48 basic and 16 custom
  colours, Save Scheme and Remove Scheme, and the Custom Color Selector with
  its hue, saturation and luminosity arithmetic. The colours apply to the
  desktop's own windows, menus and dialogs. Applications keep the colours of
  their own toolkit.
- **Fonts.** The fonts are those fontconfig knows, which is what
  applications use.
  - Add copies a font into `~/.local/share/fonts`. With "Copy Fonts to
    Windows Directory" cleared it puts a link there instead, and the font
    stays where it is.
  - Remove deletes a font that is in that directory, if asked to delete the
    file. Any other font, including every font that belongs to the system,
    is hidden instead by a rule in
    `~/.config/fontconfig/conf.d/60-win31de.conf`, and adding it again takes
    the rule away. Nothing outside the home directory is changed.
  - The TrueType options are rules in the same file. "Enable TrueType Fonts"
    cleared hides every font in TrueType format, which on most systems is
    nearly all of them; "Show Only TrueType Fonts in Applications" hides
    every other format. The desktop's own lettering is not affected by
    either. "Restart Now" logs out.
  - Bitmap fonts are listed with their sizes, but many systems (Debian among
    them) switch bitmap fonts off altogether, and then adding one fails.
- **Mouse.** Double Click Speed (with the TEST pad) and Mouse Trails work
  everywhere. Mouse Tracking Speed and Swap Left/Right Buttons need the
  desktop to own the mouse, so they are greyed unless it runs as the login
  session with input through the seat. Tap to Click is an addition to the
  original dialog: with it ticked, a tap on a touchpad is a click (two
  fingers for the right button, three for the middle). It is greyed unless
  the login session has a touchpad, and is off to begin with.
- **Desktop.** Pattern (the original thirteen names, redrawn, with Edit
  Pattern), Wallpaper (pictures in `~/.local/share/win31de/wallpapers`, or
  any picture by its path; centred or tiled), Fast "Alt+Tab" Switching,
  Screen Saver (Blank Screen, Marquee, Mystify and Starfield Simulation,
  with Delay, Test and Setup; no passwords), Icon Spacing and Wrap Title,
  Sizing Grid Granularity and Border Width, and Cursor Blink Rate. The grid
  and border width apply to the desktop's own frames and windows.
- **Keyboard.** Delay Before First Repeat and Repeat Rate. The desktop
  repeats keys itself for its own windows and tells Wayland applications the
  rate to use.
- **Date/Time.** The fields follow the system's date and time format. OK
  sets the clock through `timedatectl`, which asks the system's permission
  (polkit). There is no window for typing an administrator password, so
  where one is wanted the change is refused and the dialog says so. On a
  machine that keeps time from the network the clock is put back by it.
  `WIN31DE_TIMEDATECTL` names a different program.
- **Cursors.** Windows 3.1 had no such item; this one follows the one that
  Windows NT 3.1 added. Each pointer shape the desktop draws can be replaced
  by the picture in a Windows cursor file (`.cur`) or a file of an X cursor
  theme (for example under `/usr/share/icons/Adwaita/cursors`). Moving
  cursors show their first frame. Applications started afterwards get the
  same pictures through the cursor theme the desktop writes for them.

### Display size

As a login session the desktop picks its magnification from the screen: about
one step for every 96 pixels per inch the monitor reports, or from the screen
height when the monitor reports no size. The choice is written to the log
(`Screen: ... desktop size x2`). To change it:

- **Ctrl+Alt++** and **Ctrl+Alt+-** make everything one step larger or
  smaller straight away, and **Ctrl+Alt+0** goes back to the automatic size.
  The choice is remembered in `~/.config/win31de/win31de.ini`
  (`[Display]`, `Scale=2`).
- `--scale N` on the command line, or `WIN31DE_SCALE=N` in the environment,
  overrides both.

The magnification never goes so far that less than 640x480 is left. Nested in
another desktop the default is 1, because that desktop already scales the
window.

## Testing

The checks are scripted scenarios that run the compositor under Xvfb in the
container, drive it with `xdotool`, and save screenshots to `out/`:

```sh
sh scripts/docker-headless.sh tests/scenarios/startup.sh
```

`tests/scenarios/` holds scenarios for the menus and dialogs, keyboard-only
use, the pointer shapes, window management, Program Manager, Wayland clients,
X11 clients and title bars (`chrome.sh`, which uses GTK test programs and
wants `SCREEN=1600x1000`). The screenshots are checked by eye; there are no automated
assertions.

Control Panel has its own: `control.sh` (the window), `control2.sh` (using
the Mouse, Keyboard and Date/Time items), `color.sh`, `desktop.sh`,
`fonts.sh` and `cursors.sh`. `control2.sh` wants a stand-in for
`timedatectl` so that the container's clock is left alone, and
`fonts-off.sh` starts the desktop in a home directory copied from
`HOME_SEED`, to show it with TrueType fonts already turned off:

```sh
WIN31DE_TIMEDATECTL=/src/tests/fake-timedatectl sh scripts/docker-headless.sh tests/scenarios/control2.sh
```

`sysbox.sh` clicks and double-clicks the system menu box of each kind of
window. `package.sh` is a short tour that does not depend on which programs
are installed, for trying an installed package: in a container of the system
the package is for, install it with `xvfb`, `xdotool` and ImageMagick, then

```sh
sh scripts/headless-session.sh /usr/bin out/package tests/scenarios/package.sh
```

The Network window has two. The first plays against a stand-in for `nmcli`
(`tests/fake-nmcli/nmcli`, password `secret123`) that pretends to be a
machine with a wired connection and a wireless card; `FAKE_NM_MODE=nowifi`
and `FAKE_NM_MODE=stopped` with `network-plain.sh` show the window without a
card and without NetworkManager:

```sh
WIN31DE_NMCLI=/src/tests/fake-nmcli/nmcli sh scripts/docker-headless.sh tests/scenarios/network.sh
```

The second runs a real NetworkManager in a privileged container and connects
and disconnects a saved wired connection over a pair of linked interfaces:

```sh
sh scripts/docker-network.sh
```

The Drives window plays against a stand-in for UDisks
(`tests/fake-udisks.py`) on a D-Bus of its own. It offers a USB stick with
two partitions, a memory card that may not be mounted, an encrypted disk, a
blank stick, and an internal disk and an empty card reader that must not be
listed; the scenario's `disks plug` and `disks unplug` put another stick in
and take it out:

```sh
FAKE_UDISKS=1 sh scripts/docker-headless.sh tests/scenarios/drives.sh
```

The Keychain window is played against the real stores, GNOME Keyring and
KDE Wallet, on a session bus of the test's own, with `secret-tool` as the
program that saves and reads passwords. Each run makes a keychain, adds,
shows, edits and deletes passwords, locks and unlocks, changes the
keychain's password, restarts the desktop, and checks what the program
sees along the way (`checks.log`):

```sh
SESSION_BUS=1 KEYCHAIN_STORE=gnome sh scripts/docker-headless.sh tests/scenarios/keychain.sh
SESSION_BUS=1 KEYCHAIN_STORE=kde sh scripts/docker-headless.sh tests/scenarios/keychain.sh
```

`wheel.sh` scrolls a Wayland and an X11 program, and `hover.sh` checks that a
window covered by Program Manager no longer sees the pointer.
`clickthrough.sh` checks that clicks on the empty parts of Program Manager
stay there, with an application behind it. `firefox.sh` types into Firefox,
switches away and back, and with `FIREFOX_TITLEBAR=1` drags it by its own
title bar. `groups.sh`
opens every group; with `HOME_SEED=tests/seeds/apps` the home directory has a
program for each category, and with `HOME_SEED=tests/seeds/old-groups` it has
a Program Manager file saved by an older version, with everything in
Applications, to show it being sorted.

The login session's input path has its own check, which needs a privileged
container to make virtual input devices. It runs the desktop as a user who
may not open those devices, with `seatd` as the seat, then clicks, types,
switches to a second session and back, and turns the mouse wheel over a list.
On a virtual touchpad it then taps with Tap to Click off and on, and scrolls
an application with two fingers:

```sh
sh scripts/docker-seat.sh
```

Any scenario can also be played on a magnified desktop. `POINTER_SCALE`
multiplies the scenario's pointer positions to match, and `OUT_DIR` keeps the
results apart:

```sh
SCREEN=2048x1536 POINTER_SCALE=2 OUT_DIR=out/twice sh scripts/docker-headless.sh tests/scenarios/windows.sh --scale 2
```

## Known limitations

- **Checked mostly in a container.** The scenarios run nested under Xvfb with
  software rendering. The login session has been started on real hardware,
  but the pointer the desktop draws, the automatic display size and the shut
  down / restart actions have not been confirmed there.
- **Input through the seat is checked with seatd only.** The container has no
  logind and no graphics card, so joining a logind session, and giving up and
  taking back the screen when switching virtual terminals, have never been
  run. Coming back from another terminal is the part most likely to need
  work: Qt opens the graphics card itself, so the desktop restores the screen
  on its own afterwards.
- **Wireless is checked against a stand-in only.** The container has no
  wireless card, so listing networks, joining with a password and hidden
  networks have been played against a script that imitates `nmcli`'s output,
  not against a real card. Reading the status and connecting and
  disconnecting a saved wired connection have been run against a real
  NetworkManager. WPA3-only and WEP networks are set up from their
  description in `nmcli`'s list and are the least certain.
- **Drives is checked against a stand-in only.** The container has no disk
  service and nothing to plug in, so listing, mounting, unmounting, refusals
  and plugging in have been played against a script that imitates UDisks on
  D-Bus. A real UDisks, real polkit rules and real drives have not been
  tried. Optical discs are the least certain.
- **Touchpads are checked on a virtual one only.** Two-finger scrolling and
  Tap to Click have been played on a virtual touchpad through the seat; no
  real touchpad has been tried. There is no setting for the scrolling
  direction or speed.
- **Scrolling X11 programs.** XWayland does nothing with the wheel until it
  is sent an end-of-event marker that Qt's seat is too old a version to
  include, so the desktop sends that marker itself. If an XWayland ever
  objects, `WIN31DE_X11_WHEEL=buttons` sends the wheel as button presses
  instead, a whole notch at a time.
- **Old Wayland seat version.** Qt's compositor module offers `wl_seat`
  version 4 and `wl_data_device_manager` version 1. Clients that insist on
  newer versions (the `foot` terminal is one) refuse to start.
- **Programs with their own title bar** keep their own look inside the
  sizing border; libadwaita programs also keep their rounded corners. This
  has been tried with GTK 3 and GTK 4 programs and Firefox on Wayland and
  GTK 3 on X11; Chromium and Electron programs have not been tried.
- **X11 support is basic.** Windows, menus, keyboard and mouse work. The
  clipboard is not shared between X11 and Wayland programs, and there is no
  X11 drag and drop, system tray or window icon support. Only `xterm`,
  `xclock` and the GTK 3 test programs have been tried.
- **One screen**, and no setting for the keyboard layout.
- **Whole-number display sizes only.** X11 programs are enlarged rather than
  redrawn, so they look blocky on a magnified desktop.
- **Pointer over applications.** Programs that take their cursor theme from
  desktop settings instead of `XCURSOR_THEME` (GTK programs reading GNOME's
  settings, for example) keep their own pointer while it is over them.
- **Control Panel is checked in the container only.** Every item has been
  played through there, but Mouse Tracking Speed and Swap Left/Right Buttons
  (which need the login session), setting a real clock through `timedatectl`,
  and Fonts on a machine with a full set of fonts have not been run. The
  screen savers have not been timed on real hardware.
- **Keychain is checked in the container only.** GNOME Keyring 48 and KDE
  Wallet 6.13 (`kwalletd6`) were used there, each started by the desktop.
  Not tried: a store that the login manager starts and unlocks through its
  login module; newer KDE, where the wallet lives in `ksecretd` (the desktop
  looks for it, but its own unlock has not met one); wallets made before KDE
  Wallet salted its passwords, and GPG wallets, which fall back to KDE
  Wallet's own dialog; and any store other than these two, which is used
  through its own dialogs. Only the default keychain is shown, and a saved
  password's details cannot be edited.
- **Control Panel has seven items.** International, Ports, Printers, Drivers,
  Sound, Network and 386 Enhanced are not there. The Flying Windows screen
  saver and screen saver passwords are left out, and Help is disabled.
- **Colours and fonts reach only so far.** A colour scheme colours the
  desktop's own windows and dialogs, not the insides of applications. The
  font used for the desktop's own menus and dialogs cannot be changed.
- **Program Manager.** The Help menu's contents and the Shortcut Key field
  are present but disabled. There is no File Manager.

## Licence

Win31DE is free software under the GNU General Public License, version 2 or
version 3 at your choice; see [COPYING](COPYING). The two bitmap fonts built
into it are from the Wine project, under the GNU Lesser General Public
License 2.1 or later; see [assets/fonts/README.md](assets/fonts/README.md).
