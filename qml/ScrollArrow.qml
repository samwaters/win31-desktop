import QtQuick
import Win31DE

// Arrow button at the end of a scroll bar; repeats while held.
Item {
    id: arrow

    property string direction: "up"   // "up", "down", "left" or "right"
    readonly property bool down: area.pressed && area.containsMouse
    signal stepped()

    width: Theme.scrollBarSize
    height: Theme.scrollBarSize

    Rectangle { anchors.fill: parent; color: Theme.windowFrame }
    Bevel { x: 1; y: 1; width: parent.width - 2; height: parent.height - 2; pressed: arrow.down }
    PixelGlyph {
        rows: arrow.direction === "up" ? Glyphs.scrollUp
            : arrow.direction === "down" ? Glyphs.scrollDown
            : arrow.direction === "left" ? Glyphs.scrollLeft : Glyphs.scrollRight
        colors: ({ "#": arrow.enabled ? Theme.buttonText : Theme.buttonShadow })
        x: 5 + (arrow.down ? 1 : 0)
        y: 5 + (arrow.down ? 1 : 0)
        width: implicitWidth
        height: implicitHeight
    }

    MouseArea {
        id: area
        anchors.fill: parent
        // The second press of a quick pair arrives as a double click.
        function begin() {
            arrow.stepped()
            repeat.interval = 300
            repeat.start()
        }
        onPressed: begin()
        onDoubleClicked: begin()
        onReleased: repeat.stop()
        onCanceled: repeat.stop()
    }
    Timer {
        id: repeat
        repeat: true
        onTriggered: {
            interval = 50
            if (arrow.down)
                arrow.stepped()
        }
    }
}
