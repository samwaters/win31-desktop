import QtQuick

// Alt+Tab switcher: shows the icon and title of the window that will be
// activated when Alt is released.
Item {
    id: box

    property var candidates: []
    property int index: 0
    readonly property Item candidate: visible && index < candidates.length ? candidates[index] : null
    readonly property bool switching: visible

    function advance(direction) {
        if (!visible) {
            candidates = WindowManager.ordered()
            if (candidates.length < 2)
                return
            index = 0
            visible = true
        }
        index = (index + direction + candidates.length) % candidates.length
    }
    function commit() {
        if (!visible)
            return
        var window = candidate
        visible = false
        WindowManager.switchTo(window)
    }
    function cancel() { visible = false }

    visible: false
    anchors.centerIn: parent
    width: Math.max(260, caption.implicitWidth + Theme.iconSize + 60)
    height: Theme.iconSize + 28
    z: 180

    Rectangle {
        anchors.fill: parent
        color: Theme.activeCaption
        border.color: Theme.windowFrame
        border.width: 1
    }
    Rectangle {
        x: 5; y: 5
        width: parent.width - 10
        height: parent.height - 10
        color: Theme.window
    }
    AppIcon {
        x: 16
        y: Math.round((box.height - height) / 2)
        source: box.candidate ? box.candidate.iconSource : ""
        kind: box.candidate ? box.candidate.iconKind : "program"
    }
    Label {
        id: caption
        x: Theme.iconSize + 30
        y: Math.round((box.height - height) / 2)
        width: implicitWidth
        height: implicitHeight
        text: box.candidate ? box.candidate.title : ""
        font: Theme.systemFont
        bold: false
        mnemonics: false
    }
}
