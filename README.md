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
  files, with their icons from the icon theme. Programs that ask for a
  terminal are started in one. Exit Windows ends the session and, where
  systemd allows it, can shut down or restart the computer.
- **Controls.** Push buttons, check boxes, radio buttons, edit fields, list
  boxes, combo boxes, scroll bars, menus and dialog boxes drawn as in Windows
  3.1, laid out in dialog units like the originals.

Program Manager's groups, items and layout are kept in
`~/.config/win31de/progman.json`.

## Building

Requirements: CMake 3.21+, a C and C++17 compiler, Qt 6.5 or newer (Core, Gui, Qml,
Quick, Widgets, Wayland Compositor), `wayland-server`, `xcb` and
`xcb-composite`. On Debian or Ubuntu:

```sh
sudo apt install build-essential cmake ninja-build pkg-config \
    qt6-base-dev qt6-declarative-dev qt6-wayland-dev libwayland-dev \
    libxkbcommon-dev libxcb1-dev libxcb-composite0-dev \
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
- **Old Wayland seat version.** Qt's compositor module offers `wl_seat`
  version 4 and `wl_data_device_manager` version 1. Clients that insist on
  newer versions (the `foot` terminal is one) refuse to start.
- **Programs with their own title bar** keep their own look inside the
  sizing border; libadwaita programs also keep their rounded corners. This
  has been tried with GTK 3 and GTK 4 programs on Wayland and GTK 3 on X11;
  browsers and Electron programs have not been tried.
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
- **Program Manager.** The Help menu's contents and the Shortcut Key field
  are present but disabled. There is no wallpaper, colour-scheme Control
  Panel, screen saver or File Manager.
