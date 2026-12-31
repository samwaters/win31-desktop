import QtQuick

// Joins a wireless network that does not announce its name.
DialogWindow {
    id: dialog

    readonly property var kinds: ["open", "psk", "sae", "wep"]
    readonly property bool needsPassword: security.currentIndex > 0
    property var callback: null

    function show(onChoice) {
        callback = onChoice
        name.text = ""
        password.text = ""
        security.currentIndex = 1
        open()
    }

    title: "Hidden Wireless Network"
    clientWidth: Theme.dluX(210)
    clientHeight: Theme.dluY(62)
    focusChain: [name, security, password, okButton, cancelButton]
    initialFocus: name
    onAccepted: {
        if (!okButton.enabled)
            return
        var handler = callback
        var result = { ssid: name.text, kind: kinds[security.currentIndex], password: needsPassword ? password.text : "" }
        callback = null
        password.text = ""
        close()
        if (handler)
            handler(result)
    }
    onRejected: {
        callback = null
        password.text = ""
        close()
    }

    Label { x: Theme.dluX(6); y: Theme.dluY(9); width: implicitWidth; height: implicitHeight; text: "&Network Name:" }
    EditField {
        id: name
        x: Theme.dluX(62); y: Theme.dluY(7); width: Theme.dluX(94); height: Theme.dluY(12)
        mnemonic: "n"
        maximumLength: 32
    }
    Label { x: Theme.dluX(6); y: Theme.dluY(26); width: implicitWidth; height: implicitHeight; text: "&Security:" }
    ComboBox {
        id: security
        x: Theme.dluX(62); y: Theme.dluY(24); width: Theme.dluX(94); height: Theme.dluY(12)
        mnemonic: "s"
        model: ["None", "WPA or WPA2 Personal", "WPA3 Personal", "WEP"]
        currentIndex: 1
    }
    Label {
        x: Theme.dluX(6); y: Theme.dluY(43); width: implicitWidth; height: implicitHeight
        text: "&Password:"
        color: dialog.needsPassword ? Theme.windowText : Theme.grayText
    }
    EditField {
        id: password
        x: Theme.dluX(62); y: Theme.dluY(41); width: Theme.dluX(94); height: Theme.dluY(12)
        mnemonic: "p"
        password: true
        maximumLength: 64
        enabled: dialog.needsPassword
    }
    PushButton {
        id: okButton
        x: Theme.dluX(164); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        enabled: name.text !== "" && (!dialog.needsPassword || password.text !== "")
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(164); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
}
