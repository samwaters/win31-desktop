import QtQuick

// Built-in 32x32 icons, drawn from rectangles so they stay crisp. Only the
// drawing for the requested kind is instantiated.
Item {
    id: icon

    property string kind: "program"
    readonly property var kinds: ({
        "progman": progman, "group": group, "terminal": terminal, "files": files,
        "demo": demo, "calendar": calendar, "notepad": notepad, "setup": setup
    })

    width: 32
    height: 32

    Loader {
        sourceComponent: icon.kinds[icon.kind] || program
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
}
