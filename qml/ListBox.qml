import QtQuick
import Win31DE

// List box of strings with a vertical scroll bar when the rows overflow.
FocusScope {
    id: list

    property var model: []
    property int currentIndex: -1
    property bool bold: true
    property string mnemonic: ""
    readonly property int rowHeight: Math.round(Theme.dialogMetrics.height)
    readonly property int count: model ? model.length : 0
    // Like the original, the box shrinks to show only whole rows.
    readonly property int boxHeight: Math.max(1, Math.floor((height - 2) / rowHeight)) * rowHeight + 2
    signal activated(int index)
    signal selected(int index)
    signal clicked(int index)

    function select(index) {
        if (count === 0)
            return
        currentIndex = Math.max(0, Math.min(count - 1, index))
        view.positionViewAtIndex(currentIndex, ListView.Contain)
        selected(currentIndex)
    }

    implicitWidth: 120
    implicitHeight: 80

    Rectangle {
        width: parent.width
        height: list.boxHeight
        color: Theme.window
        border.color: Theme.windowFrame
        border.width: 1
    }

    ListView {
        id: view
        x: 1
        y: 1
        width: parent.width - 2 - (scroll.visible ? scroll.width - 1 : 0)
        height: list.boxHeight - 2
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: list.model

        delegate: Rectangle {
            id: row
            required property int index
            required property var modelData
            readonly property bool current: index === list.currentIndex

            width: view.width
            height: list.rowHeight
            color: current ? Theme.highlight : "transparent"

            DottedRect {
                anchors.fill: parent
                visible: row.current && list.activeFocus
                color: Theme.highlightText
            }
            Label {
                x: 2
                width: implicitWidth
                height: implicitHeight
                text: String(row.modelData)
                bold: list.bold
                mnemonics: false
                color: row.current ? Theme.highlightText : Theme.windowText
            }
            MouseArea {
                anchors.fill: parent
                onPressed: {
                    list.forceActiveFocus()
                    list.select(row.index)
                }
                onClicked: list.clicked(row.index)
                onDoubleClicked: list.activated(row.index)
            }
        }
    }

    MouseArea {
        anchors.fill: view
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => scroll.scrollBy(wheel.angleDelta.y > 0 ? -3 * list.rowHeight : 3 * list.rowHeight)
    }

    ScrollBar {
        id: scroll
        flickable: view
        x: parent.width - width
        height: list.boxHeight
        step: list.rowHeight
        visible: scrollable
    }

    Keys.onUpPressed: select(currentIndex - 1)
    Keys.onDownPressed: select(currentIndex + 1)
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Home) { select(0); event.accepted = true }
        else if (event.key === Qt.Key_End) { select(count - 1); event.accepted = true }
        else if (event.key === Qt.Key_PageUp) { select(currentIndex - Math.floor(view.height / rowHeight)); event.accepted = true }
        else if (event.key === Qt.Key_PageDown) { select(currentIndex + Math.floor(view.height / rowHeight)); event.accepted = true }
        else if (event.text.length === 1 && event.text > " " && !(event.modifiers & Qt.AltModifier)) {
            var letter = event.text.toLowerCase()
            for (var step = 1; step <= count; ++step) {
                var candidate = (Math.max(0, currentIndex) + step) % count
                if (String(model[candidate]).toLowerCase().indexOf(letter) === 0) {
                    select(candidate)
                    break
                }
            }
            event.accepted = true
        }
    }
}
