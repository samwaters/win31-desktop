import QtQuick

// Help > About, for Program Manager and Control Panel.
DialogWindow {
    id: dialog

    property var info: ({})
    property string program: "Program Manager"
    property string iconKind: "progman"

    function show() {
        info = desktopServices.systemInfo()
        open()
    }
    function thousands(value) {
        return String(Math.round(value)).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
    }

    title: "About " + program
    clientWidth: Theme.dluX(220)
    clientHeight: Theme.dluY(96)
    focusChain: [okButton]
    initialFocus: okButton
    onAccepted: close()
    onRejected: close()

    AppIcon { x: Theme.dluX(8); y: Theme.dluY(8); kind: dialog.iconKind }
    Label { x: Theme.dluX(38); y: Theme.dluY(8); width: implicitWidth; height: implicitHeight; text: "Win31DE " + dialog.program; mnemonics: false }
    Label { x: Theme.dluX(38); y: Theme.dluY(18); width: implicitWidth; height: implicitHeight; text: "Version " + (dialog.info.version || ""); mnemonics: false }
    Label { x: Theme.dluX(38); y: Theme.dluY(28); width: implicitWidth; height: implicitHeight; text: "A Windows 3.1 style desktop for Linux"; mnemonics: false }
    Rectangle { x: Theme.dluX(38); y: Theme.dluY(46); width: Theme.dluX(174); height: 1; color: Theme.windowFrame }
    Label { x: Theme.dluX(38); y: Theme.dluY(52); width: implicitWidth; height: implicitHeight; text: dialog.info.system || ""; mnemonics: false }
    Label { x: Theme.dluX(38); y: Theme.dluY(62); width: implicitWidth; height: implicitHeight; text: dialog.info.kernel || ""; mnemonics: false }
    Label { x: Theme.dluX(38); y: Theme.dluY(76); width: implicitWidth; height: implicitHeight; text: "Memory:"; mnemonics: false }
    Label {
        x: Theme.dluX(100); y: Theme.dluY(76); width: implicitWidth; height: implicitHeight
        text: thousands(dialog.info.freeKilobytes || 0) + " KB Free"
        mnemonics: false
    }
    PushButton {
        id: okButton
        x: Theme.dluX(172); y: Theme.dluY(8); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: true
        onClicked: dialog.close()
    }
}
