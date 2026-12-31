import QtQuick

// Single-line edit control: white field with a one-pixel frame. The text is
// emboldened like the rest of a dialog by overlaying a copy one pixel right.
FocusScope {
    id: field

    property alias text: input.text
    property alias readOnly: input.readOnly
    property alias maximumLength: input.maximumLength
    property bool password: false    // show asterisks instead of the text
    property string mnemonic: ""     // Alt+letter that moves the focus here
    signal accepted()

    function selectAll() { input.selectAll() }

    implicitWidth: 100
    implicitHeight: Theme.dluY(12)

    Rectangle {
        anchors.fill: parent
        color: Theme.window
        border.color: field.enabled ? Theme.windowFrame : Theme.buttonShadow
        border.width: 1
    }

    Item {
        x: 3
        y: 1
        width: parent.width - 6
        height: parent.height - 2
        clip: true

        HoverHandler { cursorShape: Qt.IBeamCursor }
        TextInput {
            id: input
            width: parent.width - 1
            height: parent.height
            focus: true
            verticalAlignment: TextInput.AlignVCenter
            font: Theme.dialogFont
            color: field.enabled ? Theme.windowText : Theme.grayText
            selectionColor: Theme.highlight
            selectedTextColor: Theme.highlightText
            renderType: TextInput.NativeRendering
            selectByMouse: true
            echoMode: field.password ? TextInput.Password : TextInput.Normal
            passwordCharacter: "*"
            onAccepted: field.accepted()

            // Alt+letter is a mnemonic for the enclosing dialog, not text.
            Keys.onPressed: (event) => {
                if (!(event.modifiers & Qt.AltModifier) || event.key < Qt.Key_A || event.key > Qt.Key_Z)
                    return
                for (var ancestor = field.parent; ancestor; ancestor = ancestor.parent) {
                    if (typeof ancestor.activateMnemonic === "function") {
                        ancestor.activateMnemonic(String.fromCharCode(event.key).toLowerCase())
                        break
                    }
                }
                event.accepted = true
            }
        }
        ShaderEffectSource {
            visible: Theme.pixelFonts
            sourceItem: input
            x: input.x + 1
            y: input.y
            width: input.width
            height: input.height
            smooth: false
        }
    }
}
