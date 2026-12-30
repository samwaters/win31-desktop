import QtQuick

// Menu bar with drop-down menus. `menus` is a list of { label, items }. The
// open menu is shown in WindowManager.overlay so it can extend past the
// window that owns the bar.
FocusScope {
    id: bar

    property var menus: []
    property int openIndex: -1
    property int leading: 0          // space kept free before the first title
    readonly property bool isOpen: openIndex >= 0
    signal triggered(string action)
    signal aboutToOpen()
    signal closed()

    function open(index) {
        if (index < 0 || index >= menus.length)
            return
        aboutToOpen()
        openIndex = index
        var title = titleRepeater.itemAt(index)
        var origin = title.mapToItem(layer, 0, Theme.menuHeight)
        popup.x = Math.round(origin.x)
        popup.y = Math.round(origin.y)
        popup.items = menus[index].items
        popup.selectFirst()
        forceActiveFocus()
    }
    function close() {
        if (!isOpen)
            return
        openIndex = -1
        closed()
    }
    function toggle(index) {
        if (openIndex === index)
            close()
        else
            open(index)
    }
    function step(direction) {
        open((openIndex + direction + menus.length) % menus.length)
    }
    // Opens the menu whose title has this mnemonic; returns whether one did.
    function openMnemonic(letter) {
        for (var i = 0; i < menus.length; ++i) {
            var label = menus[i].label
            var marker = label.indexOf("&")
            if (marker >= 0 && label.charAt(marker + 1).toLowerCase() === letter) {
                open(i)
                return true
            }
        }
        return false
    }

    implicitHeight: Theme.menuHeight + 1

    Rectangle { width: parent.width; height: Theme.menuHeight; color: Theme.menu }
    Rectangle { y: Theme.menuHeight; width: parent.width; height: 1; color: Theme.windowFrame }

    Row {
        id: titles
        x: bar.leading

        Repeater {
            id: titleRepeater
            model: bar.menus

            Rectangle {
                id: title
                required property int index
                required property var modelData
                readonly property int menuIndex: index

                width: titleLabel.implicitWidth + 2 * Theme.systemCharWidth
                height: Theme.menuHeight
                color: index === bar.openIndex ? Theme.highlight : "transparent"

                Label {
                    id: titleLabel
                    x: Theme.systemCharWidth
                    width: implicitWidth
                    height: implicitHeight
                    text: title.modelData.label
                    font: Theme.systemFont
                    bold: false
                    color: title.index === bar.openIndex ? Theme.highlightText : Theme.menuText
                }
                MouseArea {
                    anchors.fill: parent
                    onPressed: bar.toggle(title.index)
                }
            }
        }
    }

    Item {
        id: layer
        parent: WindowManager.overlay
        anchors.fill: parent
        visible: bar.isOpen
        z: 100

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: (mouse) => {
                var point = mapToItem(titles, mouse.x, mouse.y)
                var hit = titles.childAt(point.x, point.y)
                if (hit && hit.menuIndex !== undefined)
                    bar.toggle(hit.menuIndex)
                else
                    bar.close()
            }
        }

        PopupMenu {
            id: popup
            onTriggered: (action) => {
                bar.close()
                bar.triggered(action)
            }
        }
    }

    Connections {
        target: WindowManager
        function onDismissPopups() { bar.close() }
    }

    Keys.onPressed: (event) => {
        if (!isOpen)
            return
        if (event.key === Qt.Key_Escape) close()
        else if (event.key === Qt.Key_Left) step(-1)
        else if (event.key === Qt.Key_Right) step(1)
        else if (event.key === Qt.Key_Up) popup.move(-1)
        else if (event.key === Qt.Key_Down) popup.move(1)
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) popup.activateCurrent()
        else if (event.text.length === 1 && event.text > " ") popup.activateMnemonic(event.text.toLowerCase())
        event.accepted = true
    }
}
