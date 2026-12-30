import QtQuick

// File > Run.
DialogWindow {
    id: dialog

    property Item browseDialog: null
    property bool terminal: false
    signal run(string command, bool minimized, bool terminal)

    function show() {
        command.text = ""
        minimized.checked = false
        terminal = false
        open()
    }

    title: "Run"
    clientWidth: Theme.dluX(210)
    clientHeight: Theme.dluY(81)
    focusChain: [command, minimized, okButton, cancelButton, browseButton, helpButton]
    initialFocus: command
    onAccepted: {
        var commandLine = command.text.trim()
        if (commandLine === "")
            return
        close()
        run(commandLine, minimized.checked, terminal)
    }
    onRejected: close()

    Label { x: Theme.dluX(3); y: Theme.dluY(12); width: implicitWidth; height: implicitHeight; text: "&Command Line:" }
    EditField {
        id: command
        x: Theme.dluX(3); y: Theme.dluY(23); width: Theme.dluX(134); height: Theme.dluY(12)
        mnemonic: "c"
        onTextChanged: dialog.terminal = false
    }
    CheckBox {
        id: minimized
        x: Theme.dluX(3); y: Theme.dluY(42); width: Theme.dluX(71); height: Theme.dluY(12)
        text: "Run &Minimized"
    }
    PushButton {
        id: okButton
        x: Theme.dluX(165); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(165); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: browseButton
        x: Theme.dluX(165); y: Theme.dluY(40); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Browse..."
        onClicked: dialog.browseDialog.show("programs", function (result) {
            command.text = result.command
            dialog.terminal = result.terminal === true
        })
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(165); y: Theme.dluY(61); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
