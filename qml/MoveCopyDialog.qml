import QtQuick

// File > Move and File > Copy: pick the group a program item goes to.
DialogWindow {
    id: dialog

    property bool copying: false
    property string itemName: ""
    property string fromGroup: ""
    property var groupIds: []
    signal chosen(int gid, bool copying)

    function show(copy, name, from, names, ids) {
        copying = copy
        itemName = name
        fromGroup = from
        groupIds = ids
        groups.model = names
        groups.currentIndex = names.length > 0 ? 0 : -1
        open()
    }

    title: copying ? "Copy Program Item" : "Move Program Item"
    clientWidth: Theme.dluX(200)
    clientHeight: Theme.dluY(64)
    focusChain: [groups, okButton, cancelButton, helpButton]
    initialFocus: groups
    onAccepted: {
        if (groups.currentIndex < 0)
            return
        close()
        chosen(groupIds[groups.currentIndex], copying)
    }
    onRejected: close()

    Label {
        x: Theme.dluX(5); y: Theme.dluY(3); width: implicitWidth; height: implicitHeight
        text: dialog.copying ? "Copy Program Item:" : "Move Program Item:"
    }
    Label { x: Theme.dluX(80); y: Theme.dluY(3); width: implicitWidth; height: implicitHeight; text: dialog.itemName; mnemonics: false }
    Label { x: Theme.dluX(5); y: Theme.dluY(13); width: implicitWidth; height: implicitHeight; text: "From Program Group:" }
    Label { x: Theme.dluX(80); y: Theme.dluY(13); width: implicitWidth; height: implicitHeight; text: dialog.fromGroup; mnemonics: false }
    Label { x: Theme.dluX(5); y: Theme.dluY(25); width: implicitWidth; height: implicitHeight; text: "&To Group:" }
    ComboBox {
        id: groups
        x: Theme.dluX(5); y: Theme.dluY(37); width: Theme.dluX(130); height: Theme.dluY(12)
        mnemonic: "t"
    }
    PushButton {
        id: okButton
        x: Theme.dluX(154); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(154); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(154); y: Theme.dluY(44); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
