import QtQuick

// Group box: a one-pixel frame with its caption set into the top edge.
Item {
    id: group

    property string text: ""

    Rectangle {
        y: Math.floor(caption.height / 2)
        width: parent.width
        height: parent.height - y
        color: "transparent"
        border.color: Theme.windowFrame
        border.width: 1
    }
    Rectangle {
        x: 6
        width: caption.width + 4
        height: caption.height
        color: Theme.window
    }
    Label {
        id: caption
        x: 8
        width: implicitWidth
        height: implicitHeight
        text: group.text
    }
}
