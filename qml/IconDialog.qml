import QtQuick

// Change Icon: pick one of the built-in icons or an installed application's
// icon from the list, or name an icon or image file.
DialogWindow {
    id: dialog

    property Item manager: null
    property Item browseDialog: null
    property var icons: []
    property int current: 0
    property var callback: null

    function show(icon, onChosen) {
        callback = onChosen
        var list = ["builtin:program", "builtin:terminal", "builtin:files", "builtin:notepad",
                    "builtin:calendar", "builtin:setup", "builtin:demo", "builtin:group", "builtin:progman"]
        var apps = desktopServices.applications()
        for (var i = 0; i < apps.length; ++i) {
            if (apps[i].icon !== "" && list.indexOf(apps[i].icon) < 0
                    && desktopServices.iconUrl(apps[i].icon) !== "")
                list.push(apps[i].icon)
        }
        if (icon !== "" && list.indexOf(icon) < 0 && desktopServices.iconUrl(icon) !== "")
            list.unshift(icon)
        icons = list
        select(Math.max(0, list.indexOf(icon === "" ? "builtin:program" : icon)))
        open()
    }
    function select(index) {
        current = Math.max(0, Math.min(icons.length - 1, index))
        fileName.text = icons[current].indexOf("builtin:") === 0 ? "" : icons[current]
        view.positionViewAtIndex(current, ListView.Contain)
    }
    // Adds what was typed to the list when it names a usable icon.
    function useFileName() {
        var name = fileName.text.trim()
        if (name === "" || name === icons[current])
            return true
        if (desktopServices.iconUrl(name) === "")
            return false
        var known = icons.indexOf(name)
        if (known < 0) {
            icons = [name].concat(icons)
            known = 0
        }
        select(known)
        return true
    }

    title: "Change Icon"
    clientWidth: Theme.dluX(222)
    clientHeight: Theme.dluY(80)
    focusChain: [fileName, iconList, okButton, cancelButton, browseButton, helpButton]
    initialFocus: iconList
    onAccepted: {
        if (!useFileName()) {
            fileName.forceActiveFocus()
            fileName.selectAll()
            return
        }
        var handler = callback
        callback = null
        close()
        if (handler)
            handler(icons[current])
    }
    onRejected: close()

    Label { x: Theme.dluX(5); y: Theme.dluY(7); width: implicitWidth; height: implicitHeight; text: "&File Name:" }
    EditField {
        id: fileName
        x: Theme.dluX(50); y: Theme.dluY(6); width: Theme.dluX(120); height: Theme.dluY(12)
        mnemonic: "f"
    }
    Label { x: Theme.dluX(5); y: Theme.dluY(22); width: implicitWidth; height: implicitHeight; text: "&Current Icon:" }

    FocusScope {
        id: iconList
        readonly property string mnemonic: "c"
        x: Theme.dluX(50); y: Theme.dluY(34); width: Theme.dluX(120); height: Theme.dluY(41)

        Rectangle {
            anchors.fill: parent
            color: Theme.window
            border.color: Theme.windowFrame
            border.width: 1
        }
        ListView {
            id: view
            x: 1; y: 1
            width: parent.width - 2
            height: parent.height - scroll.height
            orientation: ListView.Horizontal
            clip: true
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            model: dialog.icons

            delegate: Item {
                id: cell
                required property int index
                required property var modelData
                width: Theme.iconSize + 12
                height: view.height

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    visible: cell.index === dialog.current
                    color: Theme.highlight
                }
                AppIcon {
                    x: 6
                    y: Math.floor((cell.height - height) / 2)
                    source: dialog.manager ? dialog.manager.itemIconSource(cell.modelData) : ""
                    kind: dialog.manager ? dialog.manager.itemIconKind(cell.modelData) : "program"
                }
                MouseArea {
                    anchors.fill: parent
                    onPressed: {
                        iconList.forceActiveFocus()
                        dialog.select(cell.index)
                    }
                    onDoubleClicked: dialog.accepted()
                }
            }
        }
        ScrollBar {
            id: scroll
            y: parent.height - height
            width: parent.width
            vertical: false
            flickable: view
            step: Theme.iconSize + 12
        }
        Keys.onLeftPressed: dialog.select(dialog.current - 1)
        Keys.onRightPressed: dialog.select(dialog.current + 1)
    }

    PushButton {
        id: okButton
        x: Theme.dluX(178); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(178); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: browseButton
        x: Theme.dluX(178); y: Theme.dluY(43); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Browse..."
        onClicked: dialog.browseDialog.show("icons", function (result) {
            fileName.text = result.path
            dialog.useFileName()
        })
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(178); y: Theme.dluY(60); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
