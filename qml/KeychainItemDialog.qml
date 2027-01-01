import QtQuick

// A saved password: a new one, or the name and password of one that is
// already in the keychain. What a program recorded about its own password
// (the details) is not for changing here.
DialogWindow {
    id: dialog

    property bool editing: false
    property var callback: null
    readonly property int fieldLeft: Theme.dluX(58)

    // `item` is the entry to change, or null for a new one.
    function show(item, onSave) {
        editing = item !== null
        callback = onSave
        name.text = item ? item.name : ""
        user.text = ""
        usedFor.text = ""
        password.text = ""
        open()
        if (editing)
            name.selectAll()
    }
    function forget() {
        callback = null
        password.text = ""
    }

    title: editing ? "Change Password" : "New Password"
    clientWidth: Theme.dluX(214)
    clientHeight: Theme.dluY(editing ? 56 : 76)
    focusChain: [name, user, usedFor, password, okButton, cancelButton]
    initialFocus: name
    onAccepted: {
        if (!okButton.enabled)
            return
        var handler = callback
        var result = { name: name.text, user: user.text, usedFor: usedFor.text, password: password.text }
        forget()
        close()
        if (handler)
            handler(result)
    }
    onRejected: {
        forget()
        close()
    }

    Label { x: Theme.dluX(6); y: Theme.dluY(9); width: implicitWidth; height: implicitHeight; text: "&Name:" }
    EditField {
        id: name
        x: dialog.fieldLeft; y: Theme.dluY(7); width: Theme.dluX(102); height: Theme.dluY(12)
        mnemonic: "n"
        maximumLength: 120
    }
    Label {
        x: Theme.dluX(6); y: Theme.dluY(25); width: implicitWidth; height: implicitHeight
        visible: !dialog.editing
        text: "&User Name:"
    }
    EditField {
        id: user
        x: dialog.fieldLeft; y: Theme.dluY(23); width: Theme.dluX(102); height: Theme.dluY(12)
        visible: !dialog.editing
        mnemonic: "u"
        maximumLength: 120
    }
    Label {
        x: Theme.dluX(6); y: Theme.dluY(41); width: implicitWidth; height: implicitHeight
        visible: !dialog.editing
        text: "Used &For:"
    }
    EditField {
        id: usedFor
        x: dialog.fieldLeft; y: Theme.dluY(39); width: Theme.dluX(102); height: Theme.dluY(12)
        visible: !dialog.editing
        mnemonic: "f"
        maximumLength: 120
    }
    Label {
        x: Theme.dluX(6); y: password.y + Theme.dluY(2); width: implicitWidth; height: implicitHeight
        text: "&Password:"
    }
    EditField {
        id: password
        x: dialog.fieldLeft; y: Theme.dluY(dialog.editing ? 23 : 55); width: Theme.dluX(102); height: Theme.dluY(12)
        mnemonic: "p"
        password: true
        maximumLength: 1024
    }
    Label {
        x: Theme.dluX(6); y: Theme.dluY(40); width: Theme.dluX(154); height: implicitHeight
        visible: dialog.editing
        mnemonics: false
        bold: false
        text: "Leave the password empty to keep the saved one."
    }

    PushButton {
        id: okButton
        x: Theme.dluX(168); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        enabled: name.text !== "" && (dialog.editing || password.text !== "")
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(168); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
}
