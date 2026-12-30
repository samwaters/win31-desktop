import QtQuick

// Every control in one dialog, for checking the look against the original.
// Shown when the compositor is started with --gallery.
DialogWindow {
    id: gallery

    property string choice: "one"

    title: "Controls"
    clientWidth: Theme.dluX(230)
    clientHeight: Theme.dluY(130)
    focusChain: [okButton, plainButton, checkOne, checkTwo, radioOne, radioTwo, edit, list, combo]
    initialFocus: okButton
    onAccepted: close()
    onRejected: close()

    PushButton {
        id: okButton
        x: Theme.dluX(6); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !gallery.buttonFocused
        onClicked: gallery.close()
    }
    PushButton {
        id: plainButton
        x: Theme.dluX(52); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Cancel"
    }
    PushButton {
        x: Theme.dluX(98); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
    PushButton {
        x: Theme.dluX(144); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Down"
        keyDown: true
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(26); width: Theme.dluX(86); height: Theme.dluY(60)
        text: "Options"
    }
    CheckBox {
        id: checkOne
        x: Theme.dluX(12); y: Theme.dluY(37); width: Theme.dluX(74); height: Theme.dluY(12)
        text: "&Checked"
        checked: true
    }
    CheckBox {
        id: checkTwo
        x: Theme.dluX(12); y: Theme.dluY(49); width: Theme.dluX(74); height: Theme.dluY(12)
        text: "&Unchecked"
    }
    RadioButton {
        id: radioOne
        x: Theme.dluX(12); y: Theme.dluY(61); width: Theme.dluX(74); height: Theme.dluY(12)
        text: "&First"
        checked: gallery.choice === "one"
        onClicked: gallery.choice = "one"
    }
    RadioButton {
        id: radioTwo
        x: Theme.dluX(12); y: Theme.dluY(73); width: Theme.dluX(74); height: Theme.dluY(12)
        text: "&Second"
        checked: gallery.choice === "two"
        onClicked: gallery.choice = "two"
    }

    Label { x: Theme.dluX(98); y: Theme.dluY(28); width: implicitWidth; height: implicitHeight; text: "&Edit field:" }
    EditField {
        id: edit
        x: Theme.dluX(98); y: Theme.dluY(38); width: Theme.dluX(86); height: Theme.dluY(12)
        text: "C:\\WINDOWS\\NOTEPAD.EXE"
    }
    Label { x: Theme.dluX(98); y: Theme.dluY(54); width: implicitWidth; height: implicitHeight; text: "&Drop-down list:" }
    ComboBox {
        id: combo
        x: Theme.dluX(98); y: Theme.dluY(64); width: Theme.dluX(86); height: Theme.dluY(12)
        model: ["Main", "Accessories", "Games", "StartUp", "Applications"]
        currentIndex: 0
    }

    ListBox {
        id: list
        x: Theme.dluX(6); y: Theme.dluY(92); width: Theme.dluX(86); height: Theme.dluY(34)
        model: ["Program Manager", "File Manager", "Control Panel", "Print Manager", "Clipboard Viewer", "MS-DOS Prompt"]
        currentIndex: 1
    }
    Label {
        x: Theme.dluX(98); y: Theme.dluY(84); width: implicitWidth; height: implicitHeight
        text: "MS Sans Serif, plain"
        bold: false
    }
    Label {
        x: Theme.dluX(98); y: Theme.dluY(96); width: implicitWidth; height: implicitHeight
        text: "System font"
        font: Theme.systemFont
        bold: false
    }
    Flickable {
        id: scrollTarget
        x: Theme.dluX(98); y: Theme.dluY(110); width: Theme.dluX(86); height: 1
        contentWidth: 400
    }
    ScrollBar {
        x: Theme.dluX(98); y: Theme.dluY(110); width: Theme.dluX(86)
        vertical: false
        flickable: scrollTarget
    }
    Flickable {
        id: verticalTarget
        x: Theme.dluX(200); y: Theme.dluY(6); width: 1; height: Theme.dluY(118)
        contentHeight: 600
    }
    ScrollBar {
        x: Theme.dluX(200); y: Theme.dluY(6); height: Theme.dluY(118)
        flickable: verticalTarget
    }
}
