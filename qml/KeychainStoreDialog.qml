import QtQuick

// Asks which password store the Keychain is to use. It is shown the first
// time the Keychain is opened, and again from its Store button.
DialogWindow {
    id: dialog

    property string choice: ""
    property var callback: null

    function show(current, onChoice) {
        callback = onChoice
        choice = current !== "" ? current
               : keychain.gnomeInstalled ? "gnome"
               : keychain.kdeInstalled ? "kde" : ""
        open()
    }

    title: "Password Store"
    clientWidth: Theme.dluX(214)
    clientHeight: Theme.dluY(82)
    focusChain: [gnomeButton, kdeButton, okButton, cancelButton]
    initialFocus: choice === "kde" ? kdeButton : gnomeButton
    onAccepted: {
        if (!okButton.enabled)
            return
        var handler = callback
        callback = null
        close()
        if (handler)
            handler(choice)
    }
    onRejected: {
        callback = null
        close()
    }

    Label {
        x: Theme.dluX(6); y: Theme.dluY(6); width: Theme.dluX(154); height: implicitHeight
        wrapWidth: Theme.dluX(154)
        mnemonics: false
        bold: false
        text: "Keychain keeps your passwords in a password store, where other programs can save theirs too. "
            + "Which store do you want to use?"
    }
    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(36); width: Theme.dluX(154); height: Theme.dluY(40)
        text: "Store"
    }
    RadioButton {
        id: gnomeButton
        x: Theme.dluX(12); y: Theme.dluY(48); width: implicitWidth; height: implicitHeight
        text: keychain.gnomeInstalled ? "&GNOME Keyring" : "&GNOME Keyring (not installed)"
        enabled: keychain.gnomeInstalled
        checked: dialog.choice === "gnome"
        onClicked: dialog.choice = "gnome"
    }
    RadioButton {
        id: kdeButton
        x: Theme.dluX(12); y: Theme.dluY(61); width: implicitWidth; height: implicitHeight
        text: keychain.kdeInstalled ? "&KDE Wallet" : "&KDE Wallet (not installed)"
        enabled: keychain.kdeInstalled
        checked: dialog.choice === "kde"
        onClicked: dialog.choice = "kde"
    }
    PushButton {
        id: okButton
        x: Theme.dluX(168); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        enabled: dialog.choice !== ""
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(168); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
}
