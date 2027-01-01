import QtQuick
import Win31DE

// Built-in 32x32 icons, drawn from rectangles so they stay crisp. Only the
// drawing for the requested kind is instantiated.
Item {
    id: icon

    property string kind: "program"
    readonly property var kinds: ({
        "progman": progman, "group": group, "terminal": terminal, "files": files,
        "demo": demo, "calendar": calendar, "notepad": notepad, "setup": setup,
        "network": network, "drives": drives, "keychain": keychain, "control": control, "color": colorIcon, "fonts": fonts,
        "mouse": mouse, "desktop": desktopIcon, "keyboard": keyboard, "datetime": datetime,
        "cursors": cursors, "exclamation": exclamation
    })

    width: 32
    height: 32

    Loader {
        sourceComponent: icon.kinds[icon.kind] || program
    }

    // The exclamation mark of a warning box.
    Component {
        id: exclamation
        Item {
            Rectangle { x: 2; y: 2; width: 30; height: 30; radius: 15; color: "#808080"; antialiasing: false }
            Rectangle { x: 0; y: 0; width: 30; height: 30; radius: 15; color: "#ffff00"; border.color: "#000000"; antialiasing: false }
            Rectangle { x: 13; y: 6; width: 4; height: 12; color: "#000000" }
            Rectangle { x: 14; y: 18; width: 2; height: 2; color: "#000000" }
            Rectangle { x: 13; y: 22; width: 4; height: 3; color: "#000000" }
        }
    }

    // Generic program: a small window.
    Component {
        id: program
        Item {
            Rectangle { x: 5; y: 6; width: 25; height: 23; color: "#808080" }
            Rectangle { x: 3; y: 4; width: 25; height: 23; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 4; y: 5; width: 23; height: 4; color: "#000080" }
            Rectangle { x: 4; y: 9; width: 23; height: 1; color: "#000000" }
            Rectangle { x: 5; y: 6; width: 3; height: 2; color: "#c0c0c0" }
            Rectangle { x: 22; y: 6; width: 4; height: 2; color: "#c0c0c0" }
            Rectangle { x: 7; y: 13; width: 15; height: 1; color: "#808080" }
            Rectangle { x: 7; y: 16; width: 17; height: 1; color: "#808080" }
            Rectangle { x: 7; y: 19; width: 12; height: 1; color: "#808080" }
        }
    }

    // Program Manager: overlapping windows.
    Component {
        id: progman
        Item {
            Rectangle { x: 7; y: 2; width: 20; height: 13; color: "#808080" }
            Rectangle { x: 4; y: 1; width: 19; height: 13; color: "#000080"; border.color: "#000000" }
            Rectangle { x: 5; y: 2; width: 17; height: 3; color: "#00c8c8" }
            Repeater {
                model: 8
                Rectangle {
                    required property int index
                    x: 6 + (index % 4) * 4
                    y: 6 + Math.floor(index / 4) * 3
                    width: 3; height: 2
                    color: index % 2 === 0 ? "#3030a0" : "#d0d0e8"
                }
            }
            Rectangle { x: 23; y: 6; width: 5; height: 23; color: "#808080" }
            Rectangle { x: 22; y: 9; width: 6; height: 19; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 2; y: 13; width: 22; height: 16; color: "#808080" }
            Rectangle { x: 1; y: 12; width: 21; height: 16; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 2; y: 13; width: 19; height: 2; color: "#00c8c8" }
            Rectangle { x: 3; y: 18; width: 5; height: 4; color: "#505050" }
            Rectangle { x: 11; y: 18; width: 5; height: 4; color: "#7050a0" }
            Rectangle { x: 3; y: 24; width: 10; height: 1; color: "#404040" }
            Rectangle { x: 14; y: 24; width: 5; height: 1; color: "#404040" }
        }
    }

    // Program group: one window holding six small icons.
    Component {
        id: group
        Item {
            Rectangle { x: 4; y: 4; width: 26; height: 25; color: "#808080" }
            Rectangle { x: 2; y: 3; width: 26; height: 25; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 3; y: 4; width: 24; height: 3; color: "#000080" }
            Rectangle { x: 3; y: 7; width: 24; height: 1; color: "#000000" }
            Repeater {
                model: 6
                Rectangle {
                    required property int index
                    x: 5 + (index % 3) * 7
                    y: 11 + Math.floor(index / 3) * 8
                    width: 5; height: 5
                    color: ["#c0c0c0", "#ff0000", "#0000ff", "#ffff00", "#00ff00", "#00ffff"][index]
                    border.color: "#000000"
                }
            }
        }
    }

    Component {
        id: terminal
        Item {
            Rectangle { x: 3; y: 4; width: 26; height: 20; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 5; y: 6; width: 22; height: 15; color: "#000000" }
            Rectangle { x: 7; y: 9; width: 2; height: 1; color: "#00ff00" }
            Rectangle { x: 9; y: 10; width: 2; height: 1; color: "#00ff00" }
            Rectangle { x: 11; y: 11; width: 2; height: 1; color: "#00ff00" }
            Rectangle { x: 9; y: 12; width: 2; height: 1; color: "#00ff00" }
            Rectangle { x: 7; y: 13; width: 2; height: 1; color: "#00ff00" }
            Rectangle { x: 14; y: 14; width: 6; height: 1; color: "#00ff00" }
            Rectangle { x: 13; y: 24; width: 6; height: 4; color: "#808080"; border.color: "#000000" }
            Rectangle { x: 8; y: 28; width: 16; height: 2; color: "#000000" }
        }
    }

    Component {
        id: files
        Item {
            Rectangle { x: 5; y: 5; width: 11; height: 5; color: "#ffff00"; border.color: "#000000" }
            Rectangle { x: 3; y: 8; width: 26; height: 20; color: "#ffff00"; border.color: "#000000" }
            Rectangle { x: 4; y: 9; width: 24; height: 1; color: "#ffffff" }
            Rectangle { x: 4; y: 26; width: 24; height: 1; color: "#808000" }
            Rectangle { x: 27; y: 10; width: 1; height: 17; color: "#808000" }
        }
    }

    Component {
        id: demo
        Item {
            Rectangle { x: 6; y: 3; width: 20; height: 26; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 8; y: 5; width: 16; height: 5; color: "#000080" }
            Rectangle { x: 9; y: 13; width: 6; height: 6; color: "#ff0000"; border.color: "#000000" }
            Rectangle { x: 17; y: 13; width: 6; height: 6; color: "#0000ff"; border.color: "#000000" }
            Rectangle { x: 9; y: 21; width: 14; height: 1; color: "#000000" }
            Rectangle { x: 9; y: 24; width: 11; height: 1; color: "#808080" }
        }
    }

    Component {
        id: calendar
        Item {
            Rectangle { x: 5; y: 3; width: 22; height: 26; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 6; y: 4; width: 20; height: 7; color: "#ff0000" }
            Rectangle { x: 9; y: 2; width: 2; height: 4; color: "#000000" }
            Rectangle { x: 21; y: 2; width: 2; height: 4; color: "#000000" }
            Repeater {
                model: 12
                Rectangle {
                    required property int index
                    x: 8 + (index % 4) * 5
                    y: 14 + Math.floor(index / 4) * 5
                    width: 3; height: 3
                    color: "#000080"
                }
            }
        }
    }

    Component {
        id: notepad
        Item {
            Rectangle { x: 6; y: 3; width: 20; height: 26; color: "#ffffff"; border.color: "#000000" }
            Repeater {
                model: 6
                Rectangle {
                    required property int index
                    x: 8 + index * 3; y: 1; width: 2; height: 4
                    color: "#808080"
                }
            }
            Rectangle { x: 9; y: 10; width: 14; height: 1; color: "#000080" }
            Rectangle { x: 9; y: 14; width: 14; height: 1; color: "#000080" }
            Rectangle { x: 9; y: 18; width: 14; height: 1; color: "#000080" }
            Rectangle { x: 9; y: 22; width: 10; height: 1; color: "#000080" }
        }
    }

    // Network: two computers joined by a cable.
    Component {
        id: network
        Item {
            Rectangle { x: 4; y: 4; width: 13; height: 10; color: "#808080" }
            Rectangle { x: 2; y: 2; width: 13; height: 10; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 4; y: 4; width: 9; height: 6; color: "#008080" }
            Rectangle { x: 5; y: 5; width: 4; height: 1; color: "#ffffff" }
            Rectangle { x: 4; y: 12; width: 9; height: 3; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 19; y: 17; width: 13; height: 10; color: "#808080" }
            Rectangle { x: 17; y: 15; width: 13; height: 10; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 19; y: 17; width: 9; height: 6; color: "#008080" }
            Rectangle { x: 20; y: 18; width: 4; height: 1; color: "#ffffff" }
            Rectangle { x: 19; y: 25; width: 9; height: 3; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 8; y: 15; width: 2; height: 15; color: "#000000" }
            Rectangle { x: 8; y: 29; width: 16; height: 2; color: "#000000" }
            Rectangle { x: 23; y: 28; width: 2; height: 2; color: "#000000" }
            Rectangle { x: 9; y: 16; width: 1; height: 13; color: "#ffff00" }
            Rectangle { x: 9; y: 29; width: 14; height: 1; color: "#ffff00" }
        }
    }

    // Drives: a disk drive with a diskette in front of it.
    Component {
        id: drives
        Item {
            Rectangle { x: 4; y: 6; width: 27; height: 13; color: "#808080" }
            Rectangle { x: 2; y: 4; width: 27; height: 13; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 3; y: 5; width: 25; height: 1; color: "#ffffff" }
            Rectangle { x: 6; y: 9; width: 17; height: 3; color: "#000000" }
            Rectangle { x: 7; y: 10; width: 15; height: 1; color: "#808080" }
            Rectangle { x: 24; y: 12; width: 3; height: 2; color: "#00ff00"; border.color: "#000000" }
            Rectangle { x: 12; y: 15; width: 16; height: 16; color: "#000000" }
            Rectangle { x: 13; y: 16; width: 14; height: 14; color: "#000080" }
            Rectangle { x: 16; y: 16; width: 8; height: 5; color: "#c0c0c0" }
            Rectangle { x: 21; y: 17; width: 2; height: 3; color: "#000080" }
            Rectangle { x: 15; y: 23; width: 10; height: 7; color: "#ffffff" }
            Rectangle { x: 16; y: 25; width: 8; height: 1; color: "#808080" }
            Rectangle { x: 16; y: 27; width: 8; height: 1; color: "#808080" }
        }
    }

    // Keychain: two keys, a brass one over a steel one.
    Component {
        id: keychain
        Item {
            Rectangle { x: 3; y: 16; width: 13; height: 13; radius: 6; color: "#c0c0c0"; border.color: "#000000"; antialiasing: false }
            Rectangle { x: 7; y: 20; width: 5; height: 5; radius: 2; color: "#000000"; antialiasing: false }
            Rectangle { x: 15; y: 20; width: 16; height: 5; color: "#000000" }
            Rectangle { x: 15; y: 21; width: 15; height: 3; color: "#c0c0c0" }
            Rectangle { x: 15; y: 21; width: 15; height: 1; color: "#ffffff" }
            Rectangle { x: 22; y: 24; width: 3; height: 4; color: "#000000" }
            Rectangle { x: 23; y: 24; width: 1; height: 3; color: "#c0c0c0" }
            Rectangle { x: 26; y: 24; width: 3; height: 5; color: "#000000" }
            Rectangle { x: 27; y: 24; width: 1; height: 4; color: "#c0c0c0" }

            Rectangle { x: 1; y: 2; width: 13; height: 13; radius: 6; color: "#ffff00"; border.color: "#000000"; antialiasing: false }
            Rectangle { x: 5; y: 6; width: 5; height: 5; radius: 2; color: "#000000"; antialiasing: false }
            Rectangle { x: 13; y: 6; width: 16; height: 5; color: "#000000" }
            Rectangle { x: 13; y: 7; width: 15; height: 3; color: "#ffff00" }
            Rectangle { x: 13; y: 9; width: 15; height: 1; color: "#808000" }
            Rectangle { x: 20; y: 10; width: 3; height: 4; color: "#000000" }
            Rectangle { x: 21; y: 10; width: 1; height: 3; color: "#ffff00" }
            Rectangle { x: 24; y: 10; width: 3; height: 5; color: "#000000" }
            Rectangle { x: 25; y: 10; width: 1; height: 4; color: "#ffff00" }
        }
    }

    // Set Up Applications: a computer with a diskette.
    Component {
        id: setup
        Item {
            Rectangle { x: 4; y: 3; width: 20; height: 15; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 6; y: 5; width: 16; height: 11; color: "#000080" }
            Rectangle { x: 2; y: 19; width: 24; height: 6; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 16; y: 21; width: 7; height: 1; color: "#000000" }
            Rectangle { x: 17; y: 17; width: 13; height: 13; color: "#000000" }
            Rectangle { x: 18; y: 18; width: 11; height: 11; color: "#808080" }
            Rectangle { x: 20; y: 18; width: 7; height: 4; color: "#c0c0c0" }
            Rectangle { x: 20; y: 24; width: 7; height: 5; color: "#ffffff" }
        }
    }

    // Control Panel: a computer with a clock and a mouse beside it.
    Component {
        id: control
        Item {
            Rectangle { x: 6; y: 2; width: 20; height: 15; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 8; y: 4; width: 16; height: 11; color: "#008080" }
            Rectangle { x: 10; y: 6; width: 8; height: 1; color: "#ffffff" }
            Rectangle { x: 10; y: 9; width: 11; height: 1; color: "#ffffff" }
            Rectangle { x: 12; y: 17; width: 8; height: 2; color: "#808080" }
            Rectangle { x: 3; y: 19; width: 26; height: 6; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 5; y: 22; width: 8; height: 1; color: "#000000" }
            Rectangle { x: 1; y: 23; width: 9; height: 8; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 2; y: 26; width: 7; height: 1; color: "#000000" }
            Rectangle { x: 5; y: 24; width: 1; height: 2; color: "#000000" }
            PixelGlyph {
                x: 19; y: 18; width: implicitWidth; height: implicitHeight
                colors: ({ "#": "#000000", "W": "#ffff00" })
                rows: [
                    "   ######   ",
                    " ##WWWWWW## ",
                    " #WWWW#WWW# ",
                    "#WWWWW#WWWW#",
                    "#WWWWW#WWWW#",
                    "#WWWWW#WWWW#",
                    "#WWWWW###WW#",
                    "#WWWWWWWWWW#",
                    "#WWWWWWWWWW#",
                    " #WWWWWWWW# ",
                    " ##WWWWWW## ",
                    "   ######   "
                ]
            }
        }
    }

    // Color: three crayons.
    Component {
        id: colorIcon
        Item {
            Repeater {
                model: ["#ff0000", "#00c000", "#0000ff"]
                Item {
                    id: crayon
                    required property int index
                    required property string modelData
                    x: 4 + index * 9
                    y: index === 1 ? 1 : 4
                    Rectangle { x: 2; y: 0; width: 2; height: 4; color: crayon.modelData; border.color: "#000000" }
                    Rectangle { x: 1; y: 3; width: 4; height: 4; color: crayon.modelData; border.color: "#000000" }
                    Rectangle { x: 0; y: 6; width: 6; height: 21; color: crayon.modelData; border.color: "#000000" }
                    Rectangle { x: 1; y: 11; width: 4; height: 7; color: "#ffffff" }
                    Rectangle { x: 1; y: 13; width: 4; height: 1; color: "#000000" }
                    Rectangle { x: 1; y: 15; width: 4; height: 1; color: "#000000" }
                }
            }
        }
    }

    // Fonts: letters in two sizes.
    Component {
        id: fonts
        Item {
            PixelGlyph {
                x: 1; y: 4; width: implicitWidth; height: implicitHeight
                colors: ({ "#": "#000080" })
                rows: [
                    "       ##        ",
                    "       ##        ",
                    "      ####       ",
                    "      ####       ",
                    "     ##  ##      ",
                    "     ##  ##      ",
                    "    ##    ##     ",
                    "    ##    ##     ",
                    "   ##      ##    ",
                    "   ##########    ",
                    "  ############   ",
                    "  ##        ##   ",
                    " ##          ##  ",
                    " ##          ##  ",
                    "####        #### ",
                    "####        #### "
                ]
            }
            PixelGlyph {
                x: 18; y: 15; width: implicitWidth; height: implicitHeight
                colors: ({ "#": "#ff0000" })
                rows: [
                    " ######   ",
                    "##    ##  ",
                    "      ##  ",
                    " #######  ",
                    "##    ##  ",
                    "##    ##  ",
                    "##   ###  ",
                    " #### ####"
                ]
            }
            Rectangle { x: 1; y: 26; width: 30; height: 1; color: "#000000" }
            Rectangle { x: 1; y: 28; width: 30; height: 1; color: "#808080" }
        }
    }

    // Mouse: seen from above, with its cable.
    Component {
        id: mouse
        Item {
            Rectangle { x: 15; y: 1; width: 2; height: 6; color: "#000000" }
            Rectangle { x: 15; y: 1; width: 9; height: 2; color: "#000000" }
            Rectangle { x: 10; y: 8; width: 15; height: 22; color: "#808080" }
            Rectangle { x: 8; y: 6; width: 15; height: 22; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 8; y: 14; width: 15; height: 1; color: "#000000" }
            Rectangle { x: 15; y: 6; width: 1; height: 9; color: "#000000" }
            Rectangle { x: 10; y: 8; width: 4; height: 5; color: "#c0c0c0" }
            Rectangle { x: 17; y: 8; width: 4; height: 5; color: "#c0c0c0" }
        }
    }

    // Desktop: a window on a patterned screen.
    Component {
        id: desktopIcon
        Item {
            Rectangle { x: 2; y: 3; width: 28; height: 21; color: "#c0c0c0"; border.color: "#000000" }
            Rectangle { x: 4; y: 5; width: 24; height: 17; color: "#008080" }
            Repeater {
                model: 24
                Rectangle {
                    required property int index
                    x: 5 + (index % 6) * 4 + (Math.floor(index / 6) % 2) * 2
                    y: 6 + Math.floor(index / 6) * 4
                    width: 1; height: 1
                    color: "#ffff00"
                }
            }
            Rectangle { x: 9; y: 9; width: 14; height: 10; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 10; y: 10; width: 12; height: 3; color: "#000080" }
            Rectangle { x: 12; y: 24; width: 8; height: 3; color: "#808080" }
            Rectangle { x: 7; y: 27; width: 18; height: 3; color: "#c0c0c0"; border.color: "#000000" }
        }
    }

    // Keyboard.
    Component {
        id: keyboard
        Item {
            Rectangle { x: 3; y: 11; width: 29; height: 15; color: "#808080" }
            Rectangle { x: 1; y: 9; width: 29; height: 15; color: "#c0c0c0"; border.color: "#000000" }
            Repeater {
                model: 24
                Rectangle {
                    required property int index
                    x: 3 + (index % 8) * 3 + (Math.floor(index / 8) % 2)
                    y: 11 + Math.floor(index / 8) * 3
                    width: 2; height: 2
                    color: "#ffffff"
                    border.color: "#000000"
                    border.width: 0
                }
            }
            Rectangle { x: 8; y: 20; width: 14; height: 2; color: "#ffffff" }
            Rectangle { x: 15; y: 3; width: 1; height: 6; color: "#000000" }
            Rectangle { x: 15; y: 3; width: 8; height: 1; color: "#000000" }
        }
    }

    // Date/Time: a calendar page with a clock.
    Component {
        id: datetime
        Item {
            Rectangle { x: 5; y: 5; width: 20; height: 22; color: "#808080" }
            Rectangle { x: 3; y: 3; width: 20; height: 22; color: "#ffffff"; border.color: "#000000" }
            Rectangle { x: 4; y: 4; width: 18; height: 5; color: "#ff0000" }
            Rectangle { x: 7; y: 1; width: 2; height: 4; color: "#000000" }
            Rectangle { x: 17; y: 1; width: 2; height: 4; color: "#000000" }
            Repeater {
                model: 9
                Rectangle {
                    required property int index
                    x: 6 + (index % 3) * 5
                    y: 11 + Math.floor(index / 3) * 4
                    width: 3; height: 2
                    color: "#000080"
                }
            }
            PixelGlyph {
                x: 18; y: 18; width: implicitWidth; height: implicitHeight
                colors: ({ "#": "#000000", "W": "#ffff00" })
                rows: [
                    "   ######   ",
                    " ##WWWWWW## ",
                    " #WWWW#WWW# ",
                    "#WWWWW#WWWW#",
                    "#WWWWW#WWWW#",
                    "#WWWWW#WWWW#",
                    "#WWWWW###WW#",
                    "#WWWWWWWWWW#",
                    "#WWWWWWWWWW#",
                    " #WWWWWWWW# ",
                    " ##WWWWWW## ",
                    "   ######   "
                ]
            }
        }
    }

    // Cursors: an arrow pointer and a cross.
    Component {
        id: cursors
        Item {
            PixelGlyph {
                x: 3; y: 2; width: implicitWidth; height: implicitHeight
                colors: ({ "#": "#000000", "W": "#ffffff" })
                rows: [
                    "#           ",
                    "##          ",
                    "#W#         ",
                    "#WW#        ",
                    "#WWW#       ",
                    "#WWWW#      ",
                    "#WWWWW#     ",
                    "#WWWWWW#    ",
                    "#WWWWWWW#   ",
                    "#WWWWWWWW#  ",
                    "#WWWWW##### ",
                    "#WW#WW#     ",
                    "#W# #WW#    ",
                    "##  #WW#    ",
                    "#    #WW#   ",
                    "     #WW#   ",
                    "      ##    "
                ]
            }
            Rectangle { x: 22; y: 14; width: 3; height: 15; color: "#000000" }
            Rectangle { x: 16; y: 20; width: 15; height: 3; color: "#000000" }
            Rectangle { x: 23; y: 15; width: 1; height: 13; color: "#ffffff" }
            Rectangle { x: 17; y: 21; width: 13; height: 1; color: "#ffffff" }
        }
    }
}
