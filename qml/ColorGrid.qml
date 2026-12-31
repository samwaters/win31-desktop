import QtQuick
import Win31DE

// A block of colour boxes in the Color dialog. One box across both blocks is
// the selected one (`selected` counts from `first`); each block has its own
// focus box, which the arrow keys move and the space bar selects.
FocusScope {
    id: grid

    property var colors: []
    property int columns: 8
    property int first: 0            // number of this block's first box
    property int selected: -1        // the selected box, over both blocks
    property int focusBox: 0
    property int boxWidth: 20
    property int boxHeight: 17
    property string mnemonic: ""
    readonly property int rows: Math.ceil(colors.length / columns)
    // `load` asks for the colour to go to the Custom Color Selector instead.
    signal picked(int index, bool load)

    function move(dx, dy) {
        var column = focusBox % columns + dx
        var row = Math.floor(focusBox / columns) + dy
        if (column < 0 || column >= columns || row < 0 || row >= rows || row * columns + column >= colors.length)
            return
        focusBox = row * columns + column
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Left) move(-1, 0)
        else if (event.key === Qt.Key_Right) move(1, 0)
        else if (event.key === Qt.Key_Up) move(0, -1)
        else if (event.key === Qt.Key_Down) move(0, 1)
        else if (event.key === Qt.Key_Home) focusBox = 0
        else if (event.key === Qt.Key_End) focusBox = colors.length - 1
        else if (event.key === Qt.Key_Space) picked(focusBox, (event.modifiers & Qt.ControlModifier) !== 0)
        else return
        event.accepted = true
    }

    Repeater {
        model: grid.colors

        Item {
            id: cell
            required property int index
            required property var modelData
            x: 3 + (index % grid.columns) * grid.boxWidth
            y: 3 + Math.floor(index / grid.columns) * grid.boxHeight
            width: grid.boxWidth - 5
            height: grid.boxHeight - 5

            Rectangle {
                visible: grid.selected === grid.first + cell.index
                x: -1; y: -1
                width: parent.width + 2
                height: parent.height + 2
                color: "#000000"
            }
            Rectangle {
                anchors.fill: parent
                color: cell.modelData
                border.color: "#000000"
                border.width: 1
            }
            DottedRect {
                visible: grid.activeFocus && grid.focusBox === cell.index
                x: -3; y: -3
                width: parent.width + 6
                height: parent.height + 6
                color: Theme.windowText
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        onPressed: (mouse) => {
            grid.forceActiveFocus()
            var column = Math.floor((mouse.x - 3) / grid.boxWidth)
            var row = Math.floor((mouse.y - 3) / grid.boxHeight)
            if (mouse.x < 3 || mouse.y < 3 || column >= grid.columns || row >= grid.rows)
                return
            // The gap to the right of and below a box belongs to no box.
            if ((mouse.x - 3) % grid.boxWidth >= grid.boxWidth - 5 || (mouse.y - 3) % grid.boxHeight >= grid.boxHeight - 5)
                return
            var index = row * grid.columns + column
            if (index >= grid.colors.length)
                return
            grid.focusBox = index
            if (!(mouse.modifiers & Qt.ShiftModifier))
                grid.picked(index, (mouse.modifiers & Qt.ControlModifier) !== 0)
        }
    }
}
