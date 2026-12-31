import QtQuick
import Win31DE

// The pair of small arrows beside a number field. It never takes the focus:
// the dialog steps the field it belongs to. Holding an arrow repeats; the
// right mouse button steps by the larger amount.
Item {
    id: spin

    readonly property int half: Math.floor(height / 2)
    readonly property int pressedPart: !area.pressed || !area.containsMouse ? 0 : area.mouseY < half ? 1 : -1
    // +1 for the upper arrow, -1 for the lower; `page` with the right button.
    signal stepped(int direction, bool page)
    signal finished()
    property bool shiftHeld: false   // Shift was down when the arrow was pressed

    implicitWidth: Theme.dluX(7)
    implicitHeight: Theme.dluY(12)

    Rectangle {
        anchors.fill: parent
        color: Theme.buttonFace
        border.color: Theme.windowFrame
        border.width: 1
    }
    Rectangle { x: 1; y: spin.half; width: parent.width - 2; height: 1; color: Theme.windowFrame }
    Rectangle {
        visible: spin.pressedPart !== 0
        x: 1
        y: spin.pressedPart > 0 ? 1 : spin.half + 1
        width: parent.width - 2
        height: spin.pressedPart > 0 ? spin.half - 1 : parent.height - spin.half - 2
        color: Theme.buttonText
    }
    PixelGlyph {
        x: Math.floor((spin.width - 5) / 2)
        y: Math.floor((spin.half - 3) / 2) + 1
        width: implicitWidth
        height: implicitHeight
        rows: ["  #  ", " ### ", "#####"]
        colors: ({ "#": spin.pressedPart > 0 ? Theme.buttonFace : Theme.buttonText })
    }
    PixelGlyph {
        x: Math.floor((spin.width - 5) / 2)
        y: spin.half + Math.floor((spin.height - spin.half - 3) / 2)
        width: implicitWidth
        height: implicitHeight
        rows: ["#####", " ### ", "  #  "]
        colors: ({ "#": spin.pressedPart < 0 ? Theme.buttonFace : Theme.buttonText })
    }

    MouseArea {
        id: area
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property bool page: false
        // The part is worked out from the press itself: `pressedPart` has
        // not caught up when the press is announced. The second press of a
        // quick pair arrives as a double click.
        function begin(mouse) {
            page = mouse.button === Qt.RightButton
            spin.shiftHeld = (mouse.modifiers & Qt.ShiftModifier) !== 0
            spin.stepped(mouse.y < spin.half ? 1 : -1, page)
            repeat.interval = 200
            repeat.start()
        }
        onPressed: (mouse) => begin(mouse)
        onDoubleClicked: (mouse) => begin(mouse)
        onReleased: { repeat.stop(); spin.finished() }
        onCanceled: repeat.stop()
    }
    Timer {
        id: repeat
        repeat: true
        onTriggered: {
            interval = 50
            if (spin.pressedPart !== 0)
                spin.stepped(spin.pressedPart, area.page)
        }
    }
}
