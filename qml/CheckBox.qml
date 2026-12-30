import QtQuick
import Win31DE

Item {
    id: box

    property string text: ""
    property bool checked: false
    readonly property string mnemonic: caption.mnemonic
    readonly property bool down: area.pressed && area.containsMouse
    signal toggled()

    function toggle() {
        checked = !checked
        toggled()
    }
    // Lets a dialog treat every control with a mnemonic alike.
    function clicked() { toggle() }

    implicitWidth: 13 + 6 + caption.implicitWidth + 3
    implicitHeight: Math.max(13, caption.implicitHeight + 2)

    PixelGlyph {
        y: Math.floor((box.height - 13) / 2)
        width: implicitWidth
        height: implicitHeight
        rows: box.checked ? (box.down ? Glyphs.checkBoxCheckedPressed : Glyphs.checkBoxChecked)
                          : (box.down ? Glyphs.checkBoxPressed : Glyphs.checkBox)
        colors: ({ "#": box.enabled ? Theme.windowFrame : Theme.grayText, "W": Theme.window })
    }

    Label {
        id: caption
        x: 19
        y: Math.floor((box.height - height) / 2)
        width: implicitWidth
        height: implicitHeight
        text: box.text
        color: box.enabled ? Theme.windowText : Theme.grayText
    }

    DottedRect {
        visible: box.activeFocus
        x: caption.x - 2
        y: caption.y - 1
        width: caption.width + 4
        height: caption.height + 2
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onPressed: box.forceActiveFocus()
        onClicked: box.toggle()
    }

    Keys.onSpacePressed: box.toggle()
}
