import QtQuick

// Task List (Ctrl+Esc, or a double-click on the desktop).
DialogWindow {
    id: tasks

    property var entries: []

    function show() {
        entries = WindowManager.ordered()
        list.model = entries.map(function (window) { return window.title })
        list.currentIndex = entries.length > 0 ? 0 : -1
        open()
    }
    function chosen() {
        return list.currentIndex >= 0 && list.currentIndex < entries.length ? entries[list.currentIndex] : null
    }
    function switchTo() {
        var window = chosen()
        close()
        WindowManager.switchTo(window)
    }
    function finish(operation) {
        close()
        operation()
    }

    title: "Task List"
    clientWidth: Theme.dluX(160)
    clientHeight: Theme.dluY(107)
    focusChain: [list, switchButton, endButton, cancelButton, cascadeButton, tileButton, arrangeButton]
    initialFocus: list
    onAccepted: switchTo()
    onRejected: close()

    ListBox {
        id: list
        x: Theme.dluX(3); y: Theme.dluY(3)
        width: Theme.dluX(154); height: Theme.dluY(63)
        onActivated: tasks.switchTo()
    }
    PushButton {
        id: switchButton
        x: Theme.dluX(1); y: Theme.dluY(70); width: Theme.dluX(45); height: Theme.dluY(14)
        text: "&Switch To"
        isDefault: true
        onClicked: tasks.switchTo()
    }
    PushButton {
        id: endButton
        x: Theme.dluX(52); y: Theme.dluY(70); width: Theme.dluX(45); height: Theme.dluY(14)
        text: "&End Task"
        onClicked: {
            var window = tasks.chosen()
            tasks.close()
            if (window)
                window.endTask()
        }
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(103); y: Theme.dluY(70); width: Theme.dluX(55); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: tasks.close()
    }
    Rectangle {
        y: Theme.dluY(87)
        width: tasks.clientWidth
        height: 1
        color: Theme.windowFrame
    }
    PushButton {
        id: cascadeButton
        x: Theme.dluX(1); y: Theme.dluY(90); width: Theme.dluX(45); height: Theme.dluY(14)
        text: "&Cascade"
        onClicked: tasks.finish(function () { WindowManager.cascade() })
    }
    PushButton {
        id: tileButton
        x: Theme.dluX(52); y: Theme.dluY(90); width: Theme.dluX(45); height: Theme.dluY(14)
        text: "&Tile"
        onClicked: tasks.finish(function () { WindowManager.tile() })
    }
    PushButton {
        id: arrangeButton
        x: Theme.dluX(103); y: Theme.dluY(90); width: Theme.dluX(55); height: Theme.dluY(14)
        text: "&Arrange Icons"
        onClicked: tasks.finish(function () { WindowManager.arrangeIcons() })
    }
}
