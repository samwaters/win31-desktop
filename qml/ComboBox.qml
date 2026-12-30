import QtQuick
import Win31DE

// Drop-down list box: shows the current entry, and opens a list below it.
FocusScope {
    id: combo

    property var model: []
    property int currentIndex: -1
    property int visibleRows: 6
    property string mnemonic: ""
    readonly property string currentText: currentIndex >= 0 && currentIndex < model.length
                                          ? String(model[currentIndex]) : ""
    readonly property bool isOpen: layer.visible
    signal activated(int index)

    function open() {
        if (model.length === 0)
            return
        var origin = combo.mapToItem(layer, 0, combo.height - 1)
        list.x = Math.round(origin.x)
        list.y = Math.round(origin.y)
        list.model = model
        list.currentIndex = currentIndex
        layer.visible = true
        forceActiveFocus()
    }
    function close() { layer.visible = false }
    function choose(index) {
        close()
        if (index < 0 || index >= model.length)
            return
        currentIndex = index
        activated(index)
    }
    function step(direction) {
        if (isOpen)
            list.select(list.currentIndex + direction)
        else if (model.length > 0)
            choose(Math.max(0, Math.min(model.length - 1, currentIndex + direction)))
    }

    implicitWidth: 120
    implicitHeight: Theme.dluY(12)

    Rectangle {
        anchors.fill: parent
        color: Theme.window
        border.color: Theme.windowFrame
        border.width: 1
    }
    Rectangle {
        x: 2; y: 2
        width: parent.width - button.width - 3
        height: parent.height - 4
        color: combo.activeFocus && !combo.isOpen ? Theme.highlight : Theme.window

        Label {
            x: 2
            y: Math.floor((parent.height - height) / 2)
            width: implicitWidth
            height: implicitHeight
            text: combo.currentText
            mnemonics: false
            color: combo.activeFocus && !combo.isOpen ? Theme.highlightText : Theme.windowText
        }
    }

    Item {
        id: button
        x: parent.width - width
        width: Theme.scrollBarSize
        height: parent.height

        Rectangle { anchors.fill: parent; color: Theme.windowFrame }
        Bevel {
            x: 1; y: 1
            width: parent.width - 2
            height: parent.height - 2
            pressed: area.pressed
        }
        PixelGlyph {
            x: 5 + (area.pressed ? 1 : 0)
            y: Math.floor((parent.height - 7) / 2) + (area.pressed ? 1 : 0)
            width: implicitWidth
            height: implicitHeight
            rows: Glyphs.arrowDown
            colors: ({ "#": Theme.buttonText })
        }
        Rectangle {
            x: 5 + (area.pressed ? 1 : 0)
            y: Math.floor((parent.height - 7) / 2) + 5 + (area.pressed ? 1 : 0)
            width: 7
            height: 2
            color: Theme.buttonText
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onPressed: {
            combo.forceActiveFocus()
            if (combo.isOpen)
                combo.close()
            else
                combo.open()
        }
    }

    Item {
        id: layer
        parent: WindowManager.overlay
        anchors.fill: parent
        visible: false
        z: 1000

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: combo.close()
        }
        ListBox {
            id: list
            width: combo.width
            height: Math.min(combo.visibleRows, Math.max(1, combo.model.length)) * rowHeight + 2
            onClicked: (index) => combo.choose(index)
        }
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Up) {
            step(-1)
        } else if (event.key === Qt.Key_Down) {
            if (event.modifiers & Qt.AltModifier)
                open()
            else
                step(1)
        } else if (event.key === Qt.Key_F4) {
            if (isOpen) close(); else open()
        } else if (isOpen && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
            choose(list.currentIndex)
        } else if (isOpen && event.key === Qt.Key_Escape) {
            close()
        } else {
            return
        }
        event.accepted = true
    }
}
