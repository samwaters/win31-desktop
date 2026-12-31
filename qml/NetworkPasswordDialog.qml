import QtQuick

// Asks for the password of a wireless network.
DialogWindow {
    id: dialog

    property string network: ""
    property var callback: null

    function show(networkName, onPassword) {
        network = networkName
        callback = onPassword
        password.text = ""
        open()
    }

    title: "Network Password"
    clientWidth: Theme.dluX(190)
    clientHeight: Theme.dluY(54)
    focusChain: [password, okButton, cancelButton]
    initialFocus: password
    onAccepted: {
        if (password.text === "")
            return
        var handler = callback
        var text = password.text
        callback = null
        password.text = ""
        close()
        if (handler)
            handler(text)
    }
    onRejected: {
        callback = null
        password.text = ""
        close()
    }

    Label {
        x: Theme.dluX(6); y: Theme.dluY(8); width: Theme.dluX(130); height: implicitHeight
        wrapWidth: Theme.dluX(130)
        mnemonics: false
        text: "Enter the password for " + dialog.network + "."
    }
    Label { x: Theme.dluX(6); y: Theme.dluY(34); width: implicitWidth; height: implicitHeight; text: "&Password:" }
    EditField {
        id: password
        x: Theme.dluX(46); y: Theme.dluY(32); width: Theme.dluX(90); height: Theme.dluY(12)
        mnemonic: "p"
        password: true
        maximumLength: 64
    }
    PushButton {
        id: okButton
        x: Theme.dluX(144); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        enabled: password.text !== ""
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(144); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
}
