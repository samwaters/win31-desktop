# Changelog

## 1.01 — 2026-12-30

Fixes and additions after the first run on real hardware. Everything here has
been checked in the Linux container at normal and double size; none of it has
yet been confirmed on hardware.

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
