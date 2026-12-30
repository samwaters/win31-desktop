import QtQuick

// Program Item Properties. `values` carries name, command, workingDir, icon,
// runMinimized and terminal; `applied` hands back the edited copy.
DialogWindow {
    id: dialog

    property var values: ({})
    property string icon: ""
    property bool terminal: false
    property Item manager: null
    property Item browseDialog: null
    property Item iconDialog: null
    signal applied(var values)

    function show(current) {
        values = current
        description.text = current.name || ""
        command.text = current.command || ""
        workingDir.text = current.workingDir || ""
        runMinimized.checked = current.runMinimized === true
        icon = current.icon || ""
        terminal = current.terminal === true
        open()
        description.selectAll()
    }
    // Uses the program's file name when no description was given.
    function defaultName(commandLine) {
        var program = commandLine.trim().split(/\s+/)[0].replace(/^["']|["']$/g, "")
        var base = program.slice(program.lastIndexOf("/") + 1)
        return base.charAt(0).toUpperCase() + base.slice(1)
    }

    title: "Program Item Properties"
    clientWidth: Theme.dluX(251)
    clientHeight: Theme.dluY(97)
    focusChain: [description, command, workingDir, runMinimized,
                 okButton, cancelButton, browseButton, iconButton, helpButton]
    initialFocus: description
    onAccepted: {
        var commandLine = command.text.trim()
        if (commandLine === "") {
            command.forceActiveFocus()
            return
        }
        close()
        applied({
            name: description.text.trim() !== "" ? description.text.trim() : defaultName(commandLine),
            command: commandLine,
            workingDir: workingDir.text.trim(),
            runMinimized: runMinimized.checked,
            icon: icon,
            terminal: terminal
        })
    }
    onRejected: close()

    Label { x: Theme.dluX(5); y: Theme.dluY(10); width: implicitWidth; height: implicitHeight; text: "&Description:" }
    Label { x: Theme.dluX(5); y: Theme.dluY(23); width: implicitWidth; height: implicitHeight; text: "&Command Line:" }
    Label { x: Theme.dluX(5); y: Theme.dluY(36); width: implicitWidth; height: implicitHeight; text: "&Working Directory:" }
    Label { x: Theme.dluX(5); y: Theme.dluY(50); width: implicitWidth; height: implicitHeight; text: "&Shortcut Key:"; color: Theme.buttonShadow }

    EditField {
        id: description
        x: Theme.dluX(77); y: Theme.dluY(6); width: Theme.dluX(105); height: Theme.dluY(12)
        mnemonic: "d"
        maximumLength: 40
    }
    EditField {
        id: command
        x: Theme.dluX(77); y: Theme.dluY(20); width: Theme.dluX(105); height: Theme.dluY(12)
        mnemonic: "c"
    }
    EditField {
        id: workingDir
        x: Theme.dluX(77); y: Theme.dluY(34); width: Theme.dluX(105); height: Theme.dluY(12)
        mnemonic: "w"
    }
    EditField {
        x: Theme.dluX(77); y: Theme.dluY(49); width: Theme.dluX(105); height: Theme.dluY(12)
        text: "None"
        readOnly: true
        enabled: false
    }
    AppIcon {
        x: Theme.dluX(24); y: Theme.dluY(65)
        source: dialog.manager ? dialog.manager.itemIconSource(dialog.icon) : ""
        kind: dialog.manager ? dialog.manager.itemIconKind(dialog.icon) : "program"
    }
    CheckBox {
        id: runMinimized
        x: Theme.dluX(77); y: Theme.dluY(65); width: Theme.dluX(111); height: Theme.dluY(12)
        text: "&Run Minimized"
    }

    PushButton {
        id: okButton
        x: Theme.dluX(191); y: Theme.dluY(6); width: Theme.dluX(55); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(191); y: Theme.dluY(23); width: Theme.dluX(55); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: browseButton
        x: Theme.dluX(191); y: Theme.dluY(43); width: Theme.dluX(55); height: Theme.dluY(14)
        text: "&Browse..."
        onClicked: dialog.browseDialog.show("programs", function (result) {
            command.text = result.command
            dialog.terminal = result.terminal === true
            if (result.name) {
                // An installed application brings its own name, icon and folder.
                description.text = result.name
                workingDir.text = result.workingDir || ""
                dialog.icon = result.icon || ""
            }
        })
    }
    PushButton {
        id: iconButton
        x: Theme.dluX(191); y: Theme.dluY(60); width: Theme.dluX(55); height: Theme.dluY(14)
        text: "Change &Icon..."
        onClicked: dialog.iconDialog.show(dialog.icon, function (chosen) { dialog.icon = chosen })
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(191); y: Theme.dluY(77); width: Theme.dluX(55); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
