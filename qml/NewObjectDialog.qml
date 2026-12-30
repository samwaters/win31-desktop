import QtQuick

// File > New: choose between a program group and a program item.
DialogWindow {
    id: dialog

    property bool wantGroup: true
    signal chosen(bool group)

    function show(groupByDefault) {
        wantGroup = groupByDefault
        open()
    }

    title: "New Program Object"
    clientWidth: Theme.dluX(162)
    clientHeight: Theme.dluY(63)
    focusChain: [groupRadio, itemRadio, okButton, cancelButton, helpButton]
    initialFocus: wantGroup ? groupRadio : itemRadio
    onAccepted: {
        close()
        chosen(wantGroup)
    }
    onRejected: close()

    GroupBox {
        x: Theme.dluX(9); y: Theme.dluY(6)
        width: Theme.dluX(95); height: Theme.dluY(41)
        text: "New"
    }
    RadioButton {
        id: groupRadio
        x: Theme.dluX(16); y: Theme.dluY(16); width: Theme.dluX(82); height: Theme.dluY(12)
        text: "Program &Group"
        checked: dialog.wantGroup
        onClicked: dialog.wantGroup = true
        Keys.onDownPressed: { dialog.wantGroup = false; itemRadio.forceActiveFocus() }
    }
    RadioButton {
        id: itemRadio
        x: Theme.dluX(16); y: Theme.dluY(29); width: Theme.dluX(82); height: Theme.dluY(12)
        text: "Program &Item"
        checked: !dialog.wantGroup
        onClicked: dialog.wantGroup = false
        Keys.onUpPressed: { dialog.wantGroup = true; groupRadio.forceActiveFocus() }
    }
    PushButton {
        id: okButton
        x: Theme.dluX(115); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(115); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(115); y: Theme.dluY(43); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
