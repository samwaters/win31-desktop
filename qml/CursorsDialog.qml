import QtQuick
import Win31DE

// Control Panel's Cursors item: the pointer shapes the desktop draws, each of
// which can be replaced by the picture in a cursor file. Windows 3.1 had no
// such item; this follows the one Windows NT 3.1 added. Nothing changes
// until OK.
DialogWindow {
    id: dialog

    // The shapes as pointerShape lists them, with the file chosen here.
    property var rows: []
    property int currentIndex: 0
    readonly property var current: currentIndex >= 0 && currentIndex < rows.length ? rows[currentIndex] : null
    readonly property var details: current && current.file !== "" ? pointerShape.inspect(current.file) : null
    readonly property int rowHeight: 36

    function show() {
        rows = pointerShape.shapes()
        currentIndex = 0
        view.positionViewAtBeginning()
        open()
    }
    function select(index) {
        if (rows.length === 0)
            return
        currentIndex = Math.max(0, Math.min(rows.length - 1, index))
        view.positionViewAtIndex(currentIndex, ListView.Contain)
    }
    function setFile(file) {
        var next = rows.slice()
        var row = next[currentIndex]
        next[currentIndex] = { shape: row.shape, name: row.name, key: row.key, file: file }
        rows = next
    }
    function browse() {
        browseDialog.show("cursors", function (result) {
            if (!result || !result.path)
                return
            if (!pointerShape.inspect(result.path).valid) {
                messageBox.ask("Control Panel", result.path.split("/").pop() + " is not a valid cursor file.",
                               ["OK"], null)
                return
            }
            dialog.setFile(result.path)
        })
    }

    title: "Cursors"
    clientWidth: Theme.dluX(232)
    clientHeight: Theme.dluY(150)
    focusChain: [list, okButton, cancelButton, defaultButton, browseButton, helpButton]
    initialFocus: list
    onAccepted: {
        var before = pointerShape.shapes()
        for (var i = 0; i < rows.length; ++i) {
            if (rows[i].file === before[i].file)
                continue
            pointerShape.replace(rows[i].shape, rows[i].file)
            if (rows[i].file !== "")
                settings.store("Cursors", rows[i].key, rows[i].file)
            else
                settings.remove("Cursors", rows[i].key)
        }
        close()
    }
    onRejected: close()

    MessageDialog { id: messageBox }
    BrowseDialog { id: browseDialog }

    Label { x: Theme.dluX(6); y: Theme.dluY(4); width: implicitWidth; height: implicitHeight; text: "&System Cursors:" }
    FocusScope {
        id: list

        readonly property string mnemonic: "s"

        x: Theme.dluX(6); y: Theme.dluY(14)
        width: Theme.dluX(112)
        height: 3 * dialog.rowHeight + 2

        Rectangle {
            anchors.fill: parent
            color: Theme.window
            border.color: Theme.windowFrame
            border.width: 1
        }
        ListView {
            id: view
            x: 1; y: 1
            width: parent.width - 2 - (scroll.width - 1)
            height: parent.height - 2
            clip: true
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            model: dialog.rows

            delegate: Rectangle {
                id: row
                required property int index
                required property var modelData
                readonly property bool current: index === dialog.currentIndex

                width: view.width
                height: dialog.rowHeight
                color: current ? Theme.highlight : "transparent"

                DottedRect {
                    anchors.fill: parent
                    visible: row.current && list.activeFocus
                    color: Theme.highlightText
                }
                // The picture keeps its own colours, so it stands on a patch
                // of the window colour whatever the row's.
                Rectangle {
                    x: 2; y: 2; width: 32; height: 32
                    color: Theme.buttonFace
                    clip: true
                    Image {
                        anchors.centerIn: parent
                        source: pointerShape.pictureUrl(row.modelData.shape, row.modelData.file)
                        smooth: false
                    }
                }
                Label {
                    x: 42
                    y: Math.round((row.height - height) / 2)
                    width: implicitWidth; height: implicitHeight
                    mnemonics: false
                    text: row.modelData.name
                    color: row.current ? Theme.highlightText : Theme.windowText
                }
                MouseArea {
                    anchors.fill: parent
                    onPressed: {
                        list.forceActiveFocus()
                        dialog.select(row.index)
                    }
                    onDoubleClicked: dialog.browse()
                }
            }
        }
        MouseArea {
            anchors.fill: view
            acceptedButtons: Qt.NoButton
            onWheel: (wheel) => scroll.scrollBy(wheel.angleDelta.y > 0 ? -dialog.rowHeight : dialog.rowHeight)
        }
        ScrollBar {
            id: scroll
            flickable: view
            x: parent.width - width
            height: parent.height
            step: dialog.rowHeight
        }

        Keys.onUpPressed: dialog.select(dialog.currentIndex - 1)
        Keys.onDownPressed: dialog.select(dialog.currentIndex + 1)
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Home) { dialog.select(0); event.accepted = true }
            else if (event.key === Qt.Key_End) { dialog.select(dialog.rows.length - 1); event.accepted = true }
            else if (event.key === Qt.Key_PageUp) { dialog.select(dialog.currentIndex - 3); event.accepted = true }
            else if (event.key === Qt.Key_PageDown) { dialog.select(dialog.currentIndex + 3); event.accepted = true }
            else if (event.text.length === 1 && event.text > " " && !(event.modifiers & Qt.AltModifier)) {
                var letter = event.text.toLowerCase()
                for (var step = 1; step <= dialog.rows.length; ++step) {
                    var candidate = (dialog.currentIndex + step) % dialog.rows.length
                    if (dialog.rows[candidate].name.toLowerCase().indexOf(letter) === 0) {
                        dialog.select(candidate)
                        break
                    }
                }
                event.accepted = true
            }
        }
    }

    // The selected pointer at twice its size.
    Rectangle {
        id: preview
        x: Theme.dluX(124); y: Theme.dluY(14)
        width: 70; height: 70
        color: Theme.buttonFace
        border.color: Theme.windowFrame
        border.width: 1
        clip: true

        Image {
            anchors.centerIn: parent
            source: dialog.current ? pointerShape.pictureUrl(dialog.current.shape, dialog.current.file) : ""
            smooth: false
            scale: 2
        }
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(14) + list.height + Theme.dluY(4)
        width: Theme.dluX(164); height: Theme.dluY(44)
        text: "Cursor Information"

        Label { x: Theme.dluX(6); y: Theme.dluY(11); width: implicitWidth; height: implicitHeight; text: "File Name:" }
        Item {
            x: Theme.dluX(48); y: Theme.dluY(11)
            width: Theme.dluX(112); height: fileLabel.height
            clip: true
            Label {
                id: fileLabel
                width: implicitWidth; height: implicitHeight
                mnemonics: false
                bold: false
                text: !dialog.current ? "" : dialog.current.file === "" ? "(Windows Default)"
                                                                       : dialog.current.file.split("/").pop()
            }
        }
        Label { x: Theme.dluX(6); y: Theme.dluY(21); width: implicitWidth; height: implicitHeight; text: "Size:" }
        Label {
            x: Theme.dluX(48); y: Theme.dluY(21); width: implicitWidth; height: implicitHeight
            mnemonics: false
            bold: false
            text: dialog.details ? dialog.details.width + " x " + dialog.details.height : "32 x 32"
        }
        Label { x: Theme.dluX(6); y: Theme.dluY(31); width: implicitWidth; height: implicitHeight; text: "Hot Spot:" }
        Label {
            x: Theme.dluX(48); y: Theme.dluY(31); width: implicitWidth; height: implicitHeight
            mnemonics: false
            bold: false
            text: dialog.details ? dialog.details.hotX + ", " + dialog.details.hotY : "(Windows Default)"
        }
    }

    PushButton {
        id: okButton
        x: Theme.dluX(178); y: Theme.dluY(6); width: Theme.dluX(48); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(178); y: Theme.dluY(24); width: Theme.dluX(48); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: defaultButton
        x: Theme.dluX(178); y: Theme.dluY(46); width: Theme.dluX(48); height: Theme.dluY(14)
        text: "Set &Default"
        enabled: dialog.current !== null && dialog.current.file !== ""
        onClicked: dialog.setFile("")
    }
    PushButton {
        id: browseButton
        x: Theme.dluX(178); y: Theme.dluY(64); width: Theme.dluX(48); height: Theme.dluY(14)
        text: "&Browse..."
        onClicked: dialog.browse()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(178); y: Theme.dluY(84); width: Theme.dluX(48); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
