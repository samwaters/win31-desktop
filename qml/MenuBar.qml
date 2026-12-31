import QtQuick

// Menu bar with drop-down menus. `menus` is a list of { label, items }. The
// open menu is shown in WindowManager.overlay so it can extend past the
// window that owns the bar.
FocusScope {
    id: bar

    property var menus: []
    // Keyboard menu mode, as in the original: `openIndex` is the highlighted
    // title, and `dropped` says whether its menu is showing. Alt or F10
    // highlights the first title without dropping it; a letter, Enter or an
    // arrow then drops a menu.
    property int openIndex: -1
    property bool dropped: false
    property int leading: 0          // space kept free before the first title
    readonly property bool isOpen: openIndex >= 0
    signal triggered(string action)
    signal aboutToOpen()
    signal closed()

    function select(index, drop) {
        if (index < 0 || index >= menus.length)
            return
        if (!isOpen)
            aboutToOpen()
        openIndex = index
        dropped = drop
        if (drop) {
            var title = titleRepeater.itemAt(index)
            var origin = title.mapToItem(layer, 0, Theme.menuHeight)
            popup.x = Math.round(origin.x)
            popup.y = Math.round(origin.y)
            popup.items = menus[index].items
            popup.selectFirst()
        }
        forceActiveFocus()
    }
    // Highlights a title without dropping its menu.
    function arm(index) { select(index, false) }
    function open(index) { select(index, true) }
    function close() {
        if (!isOpen)
            return
        openIndex = -1
        dropped = false
        closed()
    }
    function toggle(index) {
        if (openIndex === index && dropped)
            close()
        else
            open(index)
    }
    function step(direction) {
        select((openIndex + direction + menus.length) % menus.length, dropped)
    }
    function titleIndex(letter) {
        for (var i = 0; i < menus.length; ++i) {
            var label = menus[i].label
            var marker = label.indexOf("&")
            if (marker >= 0 && label.charAt(marker + 1).toLowerCase() === letter)
                return i
        }
        return -1
    }
    // Opens the menu whose title has this mnemonic; returns whether one did.
    function openMnemonic(letter) {
        var index = titleIndex(letter)
        if (index >= 0)
            open(index)
        return index >= 0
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

        // With a menu open, nothing else is under the pointer.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
            onWheel: (wheel) => { wheel.accepted = true }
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
            visible: bar.dropped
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
        var letter = WindowManager.keyLetter(event)
        if (event.key === Qt.Key_Alt || event.key === Qt.Key_F10) {
            close()
        } else if (event.key === Qt.Key_Left) {
            step(-1)
        } else if (event.key === Qt.Key_Right) {
            step(1)
        } else if (!dropped) {
            if (event.key === Qt.Key_Escape) close()
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down
                     || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) open(openIndex)
            else if (letter !== "") openMnemonic(letter)
        } else if (event.key === Qt.Key_Escape) {
            // Back to the bar, with the title still highlighted.
            dropped = false
        } else if (event.key === Qt.Key_Up) {
            popup.move(-1)
        } else if (event.key === Qt.Key_Down) {
            popup.move(1)
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            popup.activateCurrent()
        } else if (letter !== "" && popup.activateMnemonic(letter) === "disabled") {
            close()
        }
        event.accepted = true
    }
}
