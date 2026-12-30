import QtQuick

// File > Exit Windows. On a machine that can be powered off from here the
// dialog also offers to shut down or restart.
DialogWindow {
    id: dialog

    property string action: "logout"
    readonly property bool powerActions: desktopServices.powerActions
    readonly property int extra: powerActions ? Theme.dluY(42) : 0
    signal confirmed(string action)

    function show() {
        action = "logout"
        open()
    }

    title: "Exit Windows"
    clientWidth: Theme.dluX(160)
    clientHeight: Theme.dluY(50) + extra
    focusChain: powerActions ? [logoutRadio, shutdownRadio, restartRadio, okButton, cancelButton]
                             : [okButton, cancelButton]
    initialFocus: okButton
    onAccepted: {
        close()
        confirmed(action)
    }
    onRejected: close()

    AppIcon { x: Theme.dluX(5); y: Theme.dluY(5); kind: "progman" }
    Label {
        x: Theme.dluX(30); y: Theme.dluY(10); width: implicitWidth; height: implicitHeight
        text: "This will end your Windows session."
    }

    RadioButton {
        id: logoutRadio
        visible: dialog.powerActions
        x: Theme.dluX(30); y: Theme.dluY(26); width: Theme.dluX(120); height: Theme.dluY(12)
        text: "&End the session"
        checked: dialog.action === "logout"
        onClicked: dialog.action = "logout"
    }
    RadioButton {
        id: shutdownRadio
        visible: dialog.powerActions
        x: Theme.dluX(30); y: Theme.dluY(39); width: Theme.dluX(120); height: Theme.dluY(12)
        text: "&Shut down the computer"
        checked: dialog.action === "shutdown"
        onClicked: dialog.action = "shutdown"
    }
    RadioButton {
        id: restartRadio
        visible: dialog.powerActions
        x: Theme.dluX(30); y: Theme.dluY(52); width: Theme.dluX(120); height: Theme.dluY(12)
        text: "&Restart the computer"
        checked: dialog.action === "restart"
        onClicked: dialog.action = "restart"
    }

    PushButton {
        id: okButton
        x: Theme.dluX(30); y: Theme.dluY(30) + dialog.extra; width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !cancelButton.activeFocus
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(90); y: Theme.dluY(30) + dialog.extra; width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
}
