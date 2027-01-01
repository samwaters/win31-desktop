import QtQuick

// Asks for the password of the keychain itself: to unlock it ("unlock"),
// to make it ("create"), or to give it another one ("change").
DialogWindow {
    id: dialog

    property string mode: "unlock"
    property string storeName: ""
    property var callback: null
    readonly property bool creating: mode === "create"
    readonly property bool changing: mode === "change"
    readonly property bool twice: creating || changing
    // The rows below the explanation, from the top.
    readonly property int firstRow: Theme.dluY(creating ? 50 : changing ? 24 : 26)
    readonly property int rowStep: Theme.dluY(16)
    readonly property int fieldLeft: Theme.dluX(66)

    function show(kind, store, onPasswords) {
        mode = kind
        storeName = store
        callback = onPasswords
        first.text = ""
        second.text = ""
        third.text = ""
        open()
    }
    function forget() {
        callback = null
        first.text = ""
        second.text = ""
        third.text = ""
    }

    title: creating ? "New Keychain" : changing ? "Change Keychain Password" : "Unlock Keychain"
    clientWidth: Theme.dluX(214)
    clientHeight: firstRow + rowStep * (changing ? 3 : creating ? 2 : 1) + Theme.dluY(4)
    focusChain: [first, second, third, okButton, cancelButton]
    initialFocus: creating ? second : first
    onAccepted: {
        if (!okButton.enabled)
            return
        var handler = callback
        var current = first.text
        var replacement = second.text
        forget()
        close()
        if (handler)
            handler(current, replacement)
    }
    onRejected: {
        forget()
        close()
    }

    Label {
        x: Theme.dluX(6); y: Theme.dluY(6); width: Theme.dluX(154); height: implicitHeight
        wrapWidth: Theme.dluX(154)
        mnemonics: false
        bold: false
        text: dialog.creating ? "There is no keychain in " + dialog.storeName + " yet. Choose a password to "
                                + "protect the new one. With your login password, it can be opened for you "
                                + "when you log in."
            : dialog.changing ? "Enter the keychain's password, then the new one twice."
            : "Enter the password of the keychain in " + dialog.storeName + "."
    }

    Label {
        x: Theme.dluX(6); y: dialog.firstRow + Theme.dluY(2); width: implicitWidth; height: implicitHeight
        visible: !dialog.creating
        text: dialog.changing ? "&Old Password:" : "&Password:"
    }
    EditField {
        id: first
        x: dialog.fieldLeft; y: dialog.firstRow; width: Theme.dluX(94); height: Theme.dluY(12)
        visible: !dialog.creating
        mnemonic: dialog.changing ? "o" : "p"
        password: true
        maximumLength: 256
    }
    Label {
        x: Theme.dluX(6); y: second.y + Theme.dluY(2); width: implicitWidth; height: implicitHeight
        visible: dialog.twice
        text: dialog.changing ? "&New Password:" : "&Password:"
    }
    EditField {
        id: second
        x: dialog.fieldLeft; y: dialog.firstRow + (dialog.changing ? dialog.rowStep : 0)
        width: Theme.dluX(94); height: Theme.dluY(12)
        visible: dialog.twice
        mnemonic: dialog.changing ? "n" : "p"
        password: true
        maximumLength: 256
    }
    Label {
        x: Theme.dluX(6); y: third.y + Theme.dluY(2); width: implicitWidth; height: implicitHeight
        visible: dialog.twice
        text: "&Type It Again:"
    }
    EditField {
        id: third
        x: dialog.fieldLeft; y: second.y + dialog.rowStep; width: Theme.dluX(94); height: Theme.dluY(12)
        visible: dialog.twice
        mnemonic: "t"
        password: true
        maximumLength: 256
    }

    PushButton {
        id: okButton
        x: Theme.dluX(168); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        enabled: dialog.twice ? second.text !== "" && second.text === third.text : first.text !== ""
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(168); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
}
