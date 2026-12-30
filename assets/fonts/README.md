# Bundled fonts

`system.ttf` and `ms_sans_serif.ttf` are the bitmap "System" and "MS Sans Serif"
fonts from the Wine project (https://www.winehq.org), copied unmodified from the
Debian `fonts-wine` package (version 10.0~repack-6).

Copyright (C) 2004 Huw D M Davies, Dmitry Timoshkov.

They are free software under the GNU Lesser General Public License, version 2.1
or (at your option) any later version. The source for both fonts (`system.sfd`,
`ms_sans_serif.sfd`) is in the `fonts/` directory of the Wine source tree.

Win31DE uses them for window titles and menus (System, 16 px) and for dialog
and icon text (MS Sans Serif, 13 px). If they cannot be loaded the shell falls
back to Liberation Sans.
