import QtQuick
import Win31DE

// Push button: black frame with notched corners (doubled for the default or
// focused button), raised face, dotted focus rectangle around the caption.
Item {
    id: button

    property string text: ""
    property bool isDefault: false
    property bool systemStyle: false   // System font, as message boxes use
    property bool keyDown: false
    readonly property bool isPushButton: true
    readonly property string mnemonic: caption.mnemonic
    readonly property bool down: (area.pressed && area.containsMouse) || keyDown
    readonly property int frameWidth: (isDefault || activeFocus) && enabled ? 2 : 1
    signal clicked()

    implicitWidth: Theme.dluX(40)
    implicitHeight: Theme.dluY(14)

    Rectangle { x: 1; width: parent.width - 2; height: button.frameWidth; color: Theme.windowFrame }
    Rectangle { x: 1; y: parent.height - button.frameWidth; width: parent.width - 2; height: button.frameWidth; color: Theme.windowFrame }
    Rectangle { y: 1; width: button.frameWidth; height: parent.height - 2; color: Theme.windowFrame }
    Rectangle { x: parent.width - button.frameWidth; y: 1; width: button.frameWidth; height: parent.height - 2; color: Theme.windowFrame }

    Bevel {
        x: button.frameWidth
        y: button.frameWidth
        width: parent.width - 2 * button.frameWidth
        height: parent.height - 2 * button.frameWidth
        pressed: button.down
    }

    Label {
        id: caption
        x: Math.floor((button.width - width) / 2) + (button.down ? 1 : 0)
        y: Math.floor((button.height - height) / 2) + (button.down ? 1 : 0)
        width: implicitWidth
        height: implicitHeight
        text: button.text
        font: button.systemStyle ? Theme.systemFont : Theme.dialogFont
        bold: !button.systemStyle
        color: button.enabled ? Theme.buttonText : Theme.buttonShadow
    }

    DottedRect {
        visible: button.activeFocus
        x: caption.x - 2
        y: caption.y - 1
        width: caption.width + 4
        height: caption.height + 3
        color: Theme.buttonText
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onPressed: button.forceActiveFocus()
        onClicked: button.clicked()
    }

    Keys.onSpacePressed: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
}
