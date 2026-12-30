import QtQuick
import Win31DE

// The owner binds `checked` and updates its own state in onClicked, so a
// group of radio buttons stays exclusive without any shared helper.
Item {
    id: radio

    property string text: ""
    property bool checked: false
    readonly property string mnemonic: caption.mnemonic
    readonly property bool down: area.pressed && area.containsMouse
    signal clicked()

    implicitWidth: 13 + 6 + caption.implicitWidth + 3
    implicitHeight: Math.max(13, caption.implicitHeight + 2)

    PixelGlyph {
        id: ring
        y: Math.floor((radio.height - 13) / 2)
        width: implicitWidth
        height: implicitHeight
        rows: radio.down ? Glyphs.radioPressed : Glyphs.radio
        colors: ({ "#": radio.enabled ? Theme.windowFrame : Theme.grayText, "W": Theme.window })
    }
    PixelGlyph {
        visible: radio.checked
        x: 3
        y: ring.y + 3
        width: implicitWidth
        height: implicitHeight
        rows: Glyphs.radioDot
        colors: ({ "#": radio.enabled ? Theme.windowFrame : Theme.grayText })
    }

    Label {
        id: caption
        x: 19
        y: Math.floor((radio.height - height) / 2)
        width: implicitWidth
        height: implicitHeight
        text: radio.text
        color: radio.enabled ? Theme.windowText : Theme.grayText
    }

    DottedRect {
        visible: radio.activeFocus
        x: caption.x - 2
        y: caption.y - 1
        width: caption.width + 4
        height: caption.height + 2
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onPressed: radio.forceActiveFocus()
        onClicked: radio.clicked()
    }

    Keys.onSpacePressed: radio.clicked()
}
