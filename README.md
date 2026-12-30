# Win31DE

Win31DE is a Linux desktop environment that looks and behaves like Windows 3.1.
It is a Wayland compositor written with Qt 6 (QML and C++): Program Manager is
the shell, and every application window gets a Windows 3.1 frame.

The Windows 3.1 source tree was used as reference material only, for metrics,
colours, strings and behaviour. No Microsoft code, bitmaps or fonts are in this
repository; the glyphs and icons are redrawn, and the fonts come from Wine (see
`assets/fonts/README.md`).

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

Requirements: CMake 3.21+, a C++17 compiler, Qt 6.5 or newer (Core, Gui, Qml,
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

Options: `--size WxH`, `--fullscreen`, `--no-xwayland`, and `--gallery`, which
opens a dialog showing every control (for visual checks).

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

## Testing

The checks are scripted scenarios that run the compositor under Xvfb in the
container, drive it with `xdotool`, and save screenshots to `out/`:

```sh
sh scripts/docker-headless.sh tests/scenarios/startup.sh
```

`tests/scenarios/` holds scenarios for the menus and dialogs, window
management, Program Manager, Wayland clients and X11 clients. The screenshots
are checked by eye; there are no automated assertions.

## Known limitations

- **Not tested on real hardware.** Everything was exercised nested under Xvfb
  with software rendering. The `eglfs` login session, GPU buffer sharing and
  the shut down / restart actions have not been run.
- **Old Wayland seat version.** Qt's compositor module offers `wl_seat`
  version 4 and `wl_data_device_manager` version 1. Clients that insist on
  newer versions (the `foot` terminal is one) refuse to start.
- **Frames are always drawn by the desktop.** Applications that insist on
  drawing their own title bar show it inside the Windows 3.1 frame.
- **X11 support is basic.** Windows, menus, keyboard and mouse work. The
  clipboard is not shared between X11 and Wayland programs, and there is no
  X11 drag and drop, system tray or window icon support. Only `xterm` and
  `xclock` have been tried.
- **One screen**, no HiDPI scaling, and no setting for the keyboard layout.
- **Program Manager.** The Help menu's contents and the Shortcut Key field
  are present but disabled. There is no wallpaper, colour-scheme Control
  Panel, screen saver or File Manager.
