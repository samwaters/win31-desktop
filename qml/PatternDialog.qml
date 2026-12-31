import QtQuick
import Win31DE

// Desktop - Edit Pattern: a pattern is eight rows of eight dots. Clicking a
// square of the large box turns its dot on or off; the small box shows the
// pattern as the desktop will. Add, Change and Remove act at once.
DialogWindow {
    id: dialog

    property var bits: [0, 0, 0, 0, 0, 0, 0, 0]
    property string loadedName: ""
    property bool dirty: false
    property bool changedList: false
    readonly property string typedName: nameCombo.editText.trim()
    // The listed pattern with exactly the name typed, or "".
    readonly property string match: nameCombo.model.indexOf(typedName) >= 0 ? typedName : ""
    readonly property string rows: bits.join(" ")
    signal chosen(string name)

    function show(name) {
        changedList = false
        nameCombo.model = Config.patternNames()
        if (nameCombo.model.indexOf(name) >= 0) {
            load(name)
        } else {
            nameCombo.editText = ""
            bits = [0, 0, 0, 0, 0, 0, 0, 0]
            loadedName = ""
            dirty = false
        }
        open()
    }
    function load(name) {
        var parts = Config.patternValue(name).split(" ")
        var loaded = []
        for (var i = 0; i < 8; ++i)
            loaded.push(parts.length === 8 ? parseInt(parts[i], 10) : 0)
        bits = loaded
        loadedName = name
        dirty = false
        nameCombo.editText = name
    }
    function dot(column, row) { return (bits[row] & (0x80 >> column)) !== 0 }
    function setDot(column, row, on) {
        if (column < 0 || column > 7 || row < 0 || row > 7 || dot(column, row) === on)
            return
        var changed = bits.slice()
        changed[row] = on ? changed[row] | (0x80 >> column) : changed[row] & ~(0x80 >> column)
        bits = changed
        dirty = true
    }
    function store() {
        var name = typedName
        Config.storePattern(name, rows)
        nameCombo.model = Config.patternNames()
        loadedName = name
        dirty = false
        changedList = true
    }
    function removeCurrent() {
        var name = match
        messageBox.ask("Control Panel", "Are you sure you want to remove the " + name + " pattern?",
                       ["&Yes", "&No"], function (choice) {
            if (choice !== 0)
                return
            Config.removePattern(name)
            nameCombo.model = Config.patternNames()
            nameCombo.editText = ""
            bits = [0, 0, 0, 0, 0, 0, 0, 0]
            loadedName = ""
            dirty = false
            changedList = true
        })
    }

    title: "Desktop - Edit Pattern"
    clientWidth: Theme.dluX(200)
    clientHeight: Theme.dluY(118)
    focusChain: [nameCombo, addButton, changeButton, removeButton, okButton, cancelButton, helpButton]
    initialFocus: nameCombo
    onAccepted: {
        var name = match
        close()
        if (name !== "")
            chosen(name)
    }
    onRejected: close()

    MessageDialog { id: messageBox }

    Label { x: Theme.dluX(4); y: Theme.dluY(6); width: implicitWidth; height: implicitHeight; text: "&Name" }
    ComboBox {
        id: nameCombo
        x: Theme.dluX(54); y: Theme.dluY(4); width: Theme.dluX(94)
        mnemonic: "n"
        editable: true
        onActivated: (index) => dialog.load(String(model[index]))
    }
    Label { x: Theme.dluX(4); y: Theme.dluY(22); width: implicitWidth; height: implicitHeight; text: "Sample" }
    Rectangle {
        x: Theme.dluX(4); y: Theme.dluY(32); width: Theme.dluX(46); height: Theme.dluY(82)
        color: Theme.desktop
        border.color: Theme.windowFrame
        border.width: 1

        Image {
            x: 1; y: 1
            width: parent.width - 2
            height: parent.height - 2
            fillMode: Image.Tile
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignTop
            smooth: false
            source: "image://pattern/" + String(Theme.windowText).slice(1) + "/" + String(Theme.desktop).slice(1)
                    + "/" + dialog.rows
        }
    }
    Rectangle {
        id: editor
        readonly property int cellWidth: Math.floor((width - 2) / 8)
        readonly property int cellHeight: Math.floor((height - 2) / 8)

        x: Theme.dluX(58); y: Theme.dluY(24); width: Theme.dluX(90); height: Theme.dluY(90)
        color: Theme.desktop
        border.color: Theme.windowFrame
        border.width: 1

        Repeater {
            model: 64

            Rectangle {
                required property int index
                x: 1 + (index % 8) * editor.cellWidth
                y: 1 + Math.floor(index / 8) * editor.cellHeight
                width: editor.cellWidth
                height: editor.cellHeight
                color: Theme.windowText
                visible: dialog.dot(index % 8, Math.floor(index / 8))
            }
        }
        MouseArea {
            property bool painting: true

            function cell(mouse) {
                return Qt.point(Math.floor((mouse.x - 1) / editor.cellWidth), Math.floor((mouse.y - 1) / editor.cellHeight))
            }

            anchors.fill: parent
            onPressed: (mouse) => {
                var at = cell(mouse)
                if (at.x < 0 || at.x > 7 || at.y < 0 || at.y > 7)
                    return
                painting = !dialog.dot(at.x, at.y)
                dialog.setDot(at.x, at.y, painting)
            }
            onPositionChanged: (mouse) => {
                var at = cell(mouse)
                dialog.setDot(at.x, at.y, painting)
            }
        }
    }

    PushButton {
        id: addButton
        x: Theme.dluX(158); y: Theme.dluY(68); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Add"
        enabled: dialog.typedName !== "" && dialog.typedName !== "(None)" && dialog.match === ""
        onClicked: dialog.store()
    }
    PushButton {
        id: changeButton
        x: Theme.dluX(158); y: Theme.dluY(84); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Change"
        enabled: dialog.match !== "" && (dialog.dirty || dialog.match !== dialog.loadedName)
        onClicked: dialog.store()
    }
    PushButton {
        id: removeButton
        x: Theme.dluX(158); y: Theme.dluY(100); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Remove"
        enabled: dialog.match !== "" && !dialog.dirty && dialog.match === dialog.loadedName
        onClicked: dialog.removeCurrent()
    }

    PushButton {
        id: okButton
        x: Theme.dluX(158); y: Theme.dluY(3); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(158); y: Theme.dluY(20); width: Theme.dluX(40); height: Theme.dluY(14)
        text: dialog.changedList ? "Close" : "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(158); y: Theme.dluY(40); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
