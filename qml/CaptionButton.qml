import QtQuick
import Win31DE

// Minimize, maximize or restore button at the right of a caption bar. The
// leftmost pixel column is the black line separating it from its neighbour.
Item {
    id: button

    property string kind: "minimize"   // "minimize", "maximize" or "restore"
    readonly property bool down: area.pressed && area.containsMouse
    signal clicked()

    width: Theme.captionButton + 1
    height: Theme.captionButton

    Rectangle { width: 1; height: parent.height; color: Theme.windowFrame }

    Bevel {
        x: 1
        width: Theme.captionButton
        height: Theme.captionButton
        pressed: button.down
    }

    PixelGlyph {
        rows: button.kind === "minimize" ? Glyphs.arrowDown
            : button.kind === "maximize" ? Glyphs.arrowUp : Glyphs.restore
        colors: ({ "#": Theme.buttonText })
        x: 6 + (button.down ? 1 : 0)
        y: (button.kind === "minimize" ? 7 : button.kind === "maximize" ? 6 : 4) + (button.down ? 2 : 0)
        width: implicitWidth
        height: implicitHeight
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: button.clicked()
    }
}
