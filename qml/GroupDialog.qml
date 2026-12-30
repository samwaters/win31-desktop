import QtQuick

// Program Group Properties: the group's description. Every group is kept in
// the one settings file, which is shown where the group file used to be.
DialogWindow {
    id: dialog

    signal applied(string name)

    function show(name) {
        description.text = name
        open()
        description.selectAll()
    }

    title: "Program Group Properties"
    clientWidth: Theme.dluX(226)
    clientHeight: Theme.dluY(63)
    focusChain: [description, okButton, cancelButton, helpButton]
    initialFocus: description
    onAccepted: {
        var name = description.text.trim()
        if (name === "")
            return
        close()
        applied(name)
    }
    onRejected: close()

    Label { x: Theme.dluX(5); y: Theme.dluY(9); width: implicitWidth; height: implicitHeight; text: "&Description:" }
    EditField {
        id: description
        x: Theme.dluX(54); y: Theme.dluY(7); width: Theme.dluX(119); height: Theme.dluY(12)
        mnemonic: "d"
        maximumLength: 30
    }
    Label { x: Theme.dluX(5); y: Theme.dluY(24); width: implicitWidth; height: implicitHeight; text: "&Group File:"; color: Theme.buttonShadow }
    EditField {
        x: Theme.dluX(54); y: Theme.dluY(22); width: Theme.dluX(119); height: Theme.dluY(12)
        text: desktopServices.stateFile
        readOnly: true
        enabled: false
    }
    PushButton {
        id: okButton
        x: Theme.dluX(180); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(180); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(180); y: Theme.dluY(43); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
