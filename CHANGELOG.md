# Changelog

## 1.07 — 2027-01-01

Keychain: a window for the passwords saved in GNOME Keyring or KDE Wallet.
It was played through against both stores in the Linux container, with a
command-line program saving and reading passwords beside it. None of it has
been confirmed on hardware yet, nor with a store that the login manager
starts.

### Added

- **Keychain window.** It starts as an icon next to Drives, and Close and
  Alt+F4 put it back to one. It lists the saved passwords and shows, adds,
  edits and deletes them; locks and unlocks the keychain; and changes the
  keychain's password.
- **A choice of password store.** The first time Keychain is opened it asks
  whether to use GNOME Keyring or KDE Wallet; the Store button asks again.
  The desktop keeps no passwords itself: the store does, and programs that
  save passwords through the Secret Service (`libsecret`) share it.
- **The chosen store starts with the desktop** and ends with it, so an
  unlocked keychain does not outlive the session.
- **The keychain's password is asked for in the desktop's own dialogs**:
  making a keychain and unlocking it with either store, and changing the
  password with GNOME Keyring. KDE Wallet changes it in its own dialog.
- Passwords cross the session bus encrypted where the store supports it.
- Test scenario `keychain.sh`, run against each store, with both stores and
  `secret-tool` in the test image.

### Changed

- **The session bus is told where the desktop's display is** when the
  desktop is the login session, so helpers the bus starts by itself open
  their windows on it. A password store's own prompt is one of them.
- Minimized programs now park from the fourth icon slot; Keychain has the
  third.
- Building needs `libgcrypt`. The packages recommend a password store.

## 1.06 — 2027-01-01

Typing into Firefox, dragging windows by their own title bar, clicks that
fell through Program Manager, smooth touchpad scrolling, and Tap to Click.
Each was reproduced and then checked in the Linux container: Firefox itself
for typing and dragging, and a virtual touchpad through the login seat for
scrolling and tapping. None of it has been confirmed on hardware yet.

### Added

- **Tap to Click** in Control Panel's Mouse item. With it ticked, a tap on a
  touchpad is a click: one finger for the left button, two for the right,
  three for the middle. It is off to begin with, and greyed unless the
  desktop runs as the login session and finds a touchpad.
- Test scenarios `firefox.sh` and `clickthrough.sh`, Firefox in the test
  image, and a virtual touchpad with tap and two-finger scroll steps in the
  seat input check.

### Changed

- **Scrolling is smooth.** Programs are now sent the exact amount scrolled.
  Qt's compositor rounds each scroll event down to a tenth of a notch, so
  fingers moved slowly on a touchpad scrolled nothing and faster ones
  scrolled in jumps. X11 programs get exact amounts too, through XWayland,
  instead of wheel-button presses a notch at a time;
  `WIN31DE_X11_WHEEL=buttons` brings the presses back.
- Two fingers on a touchpad now scroll as far as they do on other desktops;
  it was two thirds of that.

### Fixed

- **Some programs could not be typed into: Firefox was one.** A program may
  hold more than one connection to the keyboard (Firefox has its own and its
  toolkit's), and Qt's compositor sends keys to only one of them. Focus,
  keys and modifiers now go to all of a program's keyboard connections.
- **A window opened from Program Manager was not told it was the active
  one** until another window had been switched to and back. Programs that
  dim themselves, or hold back, while inactive did so from the start.
- **Dragging a window by a title bar it draws itself went wrong.** The
  window moved about half as far as the pointer, in fits. It now stays
  exactly under the pointer from where the button went down.
- **Clicks on the empty parts of a window went through it.** A click on the
  white space of Program Manager or of a group window brought forward the
  application behind it, and a double-click there was taken as one on the
  desktop and opened the Task List. Clicks now stop at the window.

## 1.05 — 2026-12-31

The mouse wheel, windows that are covered, program icons, groups by category,
and the Drives window. Everything has been checked in the Linux container at
normal and double size; Drives against a stand-in for the disk service, and
the wheel also on a virtual mouse through the login seat. The Debian, Fedora
and openSUSE packages build with the new requirements. None of it has been
confirmed on hardware yet.

### Added

- **Drives.** A window that starts as an icon next to Network. It lists the
  removable drives that are plugged in (USB sticks and disks, memory cards,
  discs), one line per partition, with size, used and free space and whether
  each is mounted, and mounts or unmounts the selected one. Close and Alt+F4
  put it back to an icon. A drive that is plugged in appears in the list and
  nothing more: it is not mounted by itself and nothing is announced.
- It works through UDisks on the system D-Bus, where polkit decides who may
  mount, so it needs no extra group and no root. Refusals, and a drive that
  is still in use, are reported in a message box. Encrypted drives are listed
  but cannot be unlocked.
- **Groups by category.** Installed programs are sorted the way a desktop
  menu sorts them: Main, Accessories and Games as before, and Development,
  Education, Graphics, Internet, Multimedia, Office and Science, with
  Applications left for what fits nowhere else. A group is only made when it
  has something in it. An existing set-up is sorted once: programs the
  desktop recognises move out of Applications; items made by hand stay.
- Test scenarios `wheel.sh`, `hover.sh`, `groups.sh` and `drives.sh`, a
  stand-in for UDisks (`tests/fake-udisks.py`), and a wheel step in the seat
  input check.

### Changed

- **Program icons.** Icons are now found by the desktop's own lookup across
  every installed icon theme, instead of through Qt and one theme, and SVG
  icons are drawn directly. Programs whose only icon is an SVG, or lives in
  a theme other than the current one, used to get the generic picture.
  `WIN31DE_ICON_THEME` names the theme to try first.
- New build requirements: Qt's DBus and Svg modules and `xcb-xtest`. UDisks
  (`udisks2`) is recommended by the packages.

### Fixed

- **The mouse wheel did not scroll X11 programs.** Xwayland ignores the wheel
  in the form Qt's compositor sends it. The wheel is now given to X11
  programs as the wheel buttons they expect.
- **Two-finger scrolling on a touchpad did nothing in a login session.** Only
  events from a real wheel were passed on; finger and continuous scrolling
  now are too.
- **A window behind another still saw the pointer.** Moving over Program
  Manager, or any of the desktop's own windows, with an application behind
  it made that application react (highlights, tooltips) and set the pointer
  shape. A window now only sees the pointer where it is not covered, and the
  wheel no longer falls through to the window behind either.
- **On a magnified desktop, a window that came under a still pointer was
  told the wrong pointer position.** A window that opened under the pointer,
  or was switched to with Alt+Tab, believed the pointer to be twice as far
  across until the mouse next moved, so turning the wheel straight away
  scrolled nothing or the wrong part. The right position now follows at
  once.
- A group that was open while new groups were made could come back to an
  icon on top of one of theirs. It now takes the next free place.

## 1.04 — 2026-12-31

Double-clicking the system menu box, and packages. The double-click has been
checked in the Linux container at normal and double size. Each of the four
packages has been built in a container of its system (Debian 13, Ubuntu
26.04, Fedora 45, openSUSE Tumbleweed), installed in a fresh one, and the
installed desktop started and driven there. The release workflow itself has
not run on GitHub yet, and none of this has been confirmed on hardware.

### Added

- **Packages.** `scripts/build-deb.sh` builds a `.deb` for Debian or Ubuntu
  and `scripts/build-rpm.sh` an `.rpm` for Fedora or openSUSE, each on the
  system it is for. `scripts/check-install.sh` asks a system's package manager
  whether the result could be installed there.
- **Releases.** A GitHub workflow builds the four packages on every push and
  pull request, and publishes them as a release when a `v*` tag is pushed.
- **Licence.** The project is now under the GNU General Public License,
  version 2 or version 3 at your choice (`COPYING`); the packages say so.
- Two test scenarios: `sysbox.sh` for the system menu box, and `package.sh`,
  a short tour for trying an installed package.

### Changed

- Package builds pass the program its version (`-DWIN31DE_VERSION=…`), so the
  About box and `--version` show the version of the package.

### Fixed

- **Double-clicking the system menu box did nothing.** The first click opened
  the menu, which then took the second click as a click outside it. A second
  click on the box within the double-click time now closes the window, as in
  Windows 3.1; a slower one only closes the menu. This covers application
  windows, the desktop's own windows, group windows (which close to their
  icon) and a maximized group's box in the menu bar.

## 1.03 — 2026-12-30

Control Panel, with its Color, Fonts, Mouse, Desktop, Keyboard, Date/Time and
Cursors items. The layouts, wording and behaviour are taken from the Windows
3.1 Control Panel; the pictures are redrawn. Every item has been checked in
the Linux container with the desktop at normal and double size, with a
stand-in for `timedatectl` behind Date/Time. None of it has yet been confirmed
on hardware; mouse speed and button swapping only take effect in a login
session, so they have not been exercised at all.

### Added

- **Control Panel.** A window of its own, opened from a new item in the Main
  group (existing set-ups get the item added once). The items are shown as
  icons, with the Settings menu and the status line describing the one
  selected, and are opened by double click, Enter or their underlined letter.
- **Color.** The original colour schemes, the clickable sample, the palette
  of basic and custom colours, Save Scheme and Remove Scheme, and the Custom
  Color Selector. A scheme colours the whole desktop when OK is chosen.
- **Fonts.** The installed fonts with a sample and size on disk; Add Fonts,
  with or without copying; Remove Font, with "Yes to All" and "Delete Font
  File From Disk"; and the TrueType options. It works on fontconfig's fonts,
  within the user's own files: a font that belongs to the system is hidden
  by a rule in the user's fontconfig settings instead of being deleted.
- **Mouse.** Double Click Speed with its TEST pad, the picture of the two
  buttons, Mouse Trails and, in the login session, Mouse Tracking Speed and
  Swap Left/Right Buttons.
- **Desktop.** Pattern and Edit Pattern, Wallpaper (centred or tiled), Fast
  "Alt+Tab" Switching, four screen savers with Delay, Test and Setup, Icon
  Spacing and Wrap Title, Sizing Grid Granularity, Border Width and Cursor
  Blink Rate.
- **Keyboard.** Delay Before First Repeat and Repeat Rate, with a Test
  field. Held keys now repeat at the chosen rate in the desktop's own
  windows and in Wayland applications.
- **Date/Time.** The date and time in the system's own order, changed by
  typing or with the arrows, and set through `timedatectl` on OK. If the
  system refuses, the dialog says why.
- **Cursors.** After the item Windows NT 3.1 added, as Windows 3.1 had none.
  A pointer shape can be replaced by a Windows cursor file or a file from an
  X cursor theme; applications started afterwards get the same pictures.
- **Controls.** Spin arrows, the short scroll bars the original used as
  sliders, editable combo boxes, list boxes with extended selection, and
  dialogs that stay open beside the one that owns them.
- **Tests.** Scenarios for Control Panel and each item, a stand-in for
  `timedatectl`, and `HOME_SEED` to start a scenario's desktop in a prepared
  home directory.

### Changed

- **Settings file.** `~/.config/win31de/win31de.ini` now also holds Control
  Panel's settings, in sections named as in `WIN.INI` and `CONTROL.INI`.
- **Windows snap to the sizing grid** when moved or sized, once a
  granularity is set in Desktop. The default is none, as before.
- **A letter typed in a list of directories** finds `[name]` as well as
  `name`, as in the original.
- **Version number** is 1.03.

### Fixed

- **Arrow buttons clicked twice in quick succession** counted only the first
  click. This affected scroll bar arrows as well as the new controls.

## 1.02 — 2026-12-30

Input without the `input` group, and a network manager. Both have been checked
in the Linux container: input through the seat with virtual devices and
`seatd`, and the Network window against a real NetworkManager (wired) and a
stand-in for `nmcli` (wireless), with the desktop at normal and double size.
Neither has yet been confirmed on hardware.

### Security

- **The `input` group is no longer needed.** In the login session the
  keyboard, mouse and touch screen are now opened through the login seat
  (`libseat`: logind where there is systemd, seatd elsewhere) instead of by
  the desktop itself. Membership of `input` lets every program the user runs
  read all keystrokes on the machine, so users added to it for Win31DE should
  be taken out again (`sudo gpasswd -d USER input`, then log in again).
  - The devices are handed over only while the session is in front, and are
    taken away when the user switches to another one.
  - If no seat can be joined the desktop logs a warning and opens the devices
    directly as before, which still needs the group.

### Added

- **Network.** A small network manager in the manner of the one Xfce uses,
  working through NetworkManager.
  - It starts minimized, as an icon named Network at the bottom of the
    desktop, and goes back to an icon when closed.
  - Status: what the machine is connected to, with the device, address and
    gateway, and whether the Internet can be reached.
  - Connections: the saved connections, with Connect and Disconnect.
  - With a wireless card: the networks in range with strength and
    protection; Connect, which asks for the password when one is needed;
    Hidden, for a network that does not announce its name; Rescan; and a box
    to turn the card off and on.
  - Passwords go to `nmcli` on standard input, not on its command line.
  - List boxes can now show columns (tab stops) and edit fields can hide
    what is typed, both as in the original controls.
- **Ctrl+Alt+F1 … F12** switch to another virtual terminal. Keys held for the
  switch are let go first, and open menus are closed, so nothing is stuck
  when the session comes back.
- **Tests.**
  - `tests/scenarios/network.sh` plays the Network window against a stand-in
    for `nmcli`, and `scripts/docker-network.sh` against a real
    NetworkManager with a wired test link.
  - `scripts/docker-seat.sh` checks input through the seat: virtual keyboard,
    mouse and tablet, a user who may not open them, clicking, typing, and
    switching to a second session and back.

### Changed

- **Building** now also needs `libseat`, `libinput`, `libudev`, `libdrm` and
  the private headers of Qt Base (see the README for the Debian package
  names). Because of the private headers, rebuild Win31DE after updating Qt.
- **Version number** is 1.02, shown in About Program Manager and by
  `--version`.

## 1.01 — 2026-12-30

Fixes and additions after the first run on real hardware. Everything here has
been checked in the Linux container, with the desktop at normal and double
size. None of it has yet been confirmed on hardware.

### Added

- **Mouse pointer drawn by the desktop.** The arrow, I-beam, hourglass, the
  four sizing arrows, the four-way move arrow, the cross and the up arrow are
  redrawn pixel for pixel in the Windows 3.1 shapes (plus a pointing hand in
  the same style) and drawn by the desktop itself rather than by the graphics
  driver.
  - The hourglass shows while a program started from Program Manager is
    loading, and the four-way arrow during Move and Size from the system menu.
  - Applications get the same pictures as a cursor theme
    (`XCURSOR_THEME=Win31DE`), and X11 programs that choose no pointer get the
    arrow.
- **Display magnification.** The whole desktop can be enlarged by a whole
  number, keeping the original pixel look.
  - The size is chosen automatically from the monitor's reported density,
    falling back to its height, and never leaves less than 640×480.
  - Ctrl+Alt+Plus and Ctrl+Alt+Minus change it while running; Ctrl+Alt+0
    returns to automatic. The choice is kept in
    `~/.config/win31de/win31de.ini`.
  - `--scale N` and `WIN31DE_SCALE` set it from outside.
  - Wayland applications are told the size and draw sharply; X11 applications
    are enlarged pixel by pixel.
- **One title bar per window.**
  - GTK programs are now asked, through the KDE server-decoration protocol, to
    leave the title bar to the desktop, as Qt programs already were through
    xdg-decoration. Ordinary GTK windows get the Windows 3.1 frame and draw no
    title bar of their own.
  - A program that always draws its own title bar (a GNOME header-bar program,
    for example) gets only the sizing border. It is moved, maximized and
    minimized with its own controls, sized by the border, and keeps the system
    menu on Alt+Space.
  - On X11 the "no decorations" hint is honoured in the same way, and a
    program can ask the desktop to move or size its window when its own bar
    or edge is dragged.
- **New windows stay on the screen.** A window that would open past the right
  or bottom edge is moved back, and one larger than the desktop is asked to
  fit.
- **Tests.** New scenarios for keyboard-only menus (`keys.sh`), pointer shapes
  (`pointer.sh`), keyboard focus between windows (`focus.sh`), magnification
  (`scale.sh`, `rescale.sh`) and title bars (`chrome.sh`). Any scenario can be
  played on a magnified desktop with `POINTER_SCALE`, and the container image
  now carries GTK 3 and GTK 4 test programs.

### Changed

- **Alt on its own** (or F10) now highlights the menu bar and waits, as in
  Windows 3.1, instead of dropping the File menu open. "Alt, then O" therefore
  opens Options rather than running File ▸ Open.
- **Inside menus** Esc steps back one level, Alt or F10 leaves, and the letter
  of a disabled item closes the menus. The system menu follows the same rules.
- **In dialogs** a letter on its own reaches its control while a button, check
  box or radio button has the focus.
- **Wayland windows** are shown by the window area the program states, so the
  shadow some programs draw around themselves is left out. Their menus are
  placed as before and can still reach past the frame.
- **Building** now needs a C compiler as well, for the generated protocol
  code. The protocol description is bundled in `protocols/`.
- **Version number** is 1.01, shown in About Program Manager and by
  `--version`.

### Fixed

- **No mouse pointer in the login session.** The pointer no longer depends on
  the graphics driver's cursor, which is the likely reason it was missing.
- **Sizing and I-beam pointers never appeared**: every window showed the
  arrow everywhere.
- **Two title bars** on GTK programs and on X11 programs that draw their own.
- **Applications were not told when they lost the keyboard** to Program
  Manager, so their text cursor kept blinking as if still active.
- **X11 windows could open smaller than the program asked**, with their
  contents cut off, when two size requests arrived close together.
