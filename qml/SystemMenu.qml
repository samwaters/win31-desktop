import QtQuick

// System (control) menu for a window or a minimized icon, plus the keyboard
// Move and Size modes it can start. Targets are DesktopWindow or anything
// offering the same doRestore / doMinimize / doMaximize / doClose interface.
FocusScope {
    id: menu

    property Item target: null
    property string mode: ""          // "", "menu", "move" or "size"
    property rect startGeometry
    // Where the box that opened the menu is, and when the mouse opened it: a
    // second click there within the double-click time closes the window.
    property rect boxRect
    property double openedByMouseAt: 0
    signal dismissed()

    function show(window, fromKeyboard) {
        target = window
        popup.items = window.mdiChild ? childItems(window) : windowItems(window)
        var anchor = window.menuAnchor()
        var origin = anchor ? anchor
                   : window.minimized ? window.iconAnchor()
                   : window.mapToItem(menu, window.capLeft, window.menuTop)
        var left = Math.round(origin.x)
        var top = window.minimized && !anchor ? Math.round(origin.y) - popup.height : Math.round(origin.y)
        popup.x = Math.max(0, Math.min(menu.width - popup.width, left))
        popup.y = Math.max(0, Math.min(menu.height - popup.height, top))
        popup.selectFirst()
        if (window.minimized)
            boxRect = Qt.rect(0, 0, 0, 0)
        else if (anchor)
            boxRect = Qt.rect(anchor.x, anchor.y - Theme.menuHeight, Theme.captionButton, Theme.menuHeight)
        else
            boxRect = window.mapToItem(menu, window.capLeft, window.capTop,
                                       Theme.captionButton, Theme.captionButton)
        openedByMouseAt = fromKeyboard ? 0 : Date.now()
        mode = "menu"
        forceActiveFocus()
    }
    function close() {
        if (mode === "")
            return
        mode = ""
        dismissed()
    }
    function windowItems(window) {
        return [
            { label: "&Restore", action: "restore", enabled: window.minimized || window.maximized },
            { label: "&Move", action: "move", enabled: !window.maximized },
            { label: "&Size", action: "size", enabled: window.resizable && !window.maximized && !window.minimized },
            { label: "Mi&nimize", action: "minimize", enabled: window.minBox && !window.minimized },
            { label: "Ma&ximize", action: "maximize", enabled: window.maxBox && !window.maximized },
            { separator: true },
            { label: "&Close", shortcut: "Alt+F4", action: "close" },
            { separator: true },
            { label: "S&witch To...", shortcut: "Ctrl+Esc", action: "switch" }
        ]
    }
    function childItems(window) {
        return [
            { label: "&Restore", action: "restore", enabled: window.minimized || window.maximized },
            { label: "&Move", action: "move", enabled: !window.maximized },
            { label: "&Size", action: "size", enabled: !window.maximized && !window.minimized },
            { label: "Mi&nimize", action: "minimize", enabled: !window.minimized },
            { label: "Ma&ximize", action: "maximize", enabled: !window.maximized },
            { separator: true },
            { label: "&Close", shortcut: "Ctrl+F4", action: "close" },
            { separator: true },
            { label: "Nex&t", shortcut: "Ctrl+F6", action: "next" }
        ]
    }
    function perform(action) {
        var window = target
        if (action === "move" || action === "size") {
            startGeometry = window.minimized
                ? Qt.rect(window.iconPosition.x, window.iconPosition.y, 0, 0)
                : Qt.rect(window.x, window.y, window.width, window.height)
            mode = action
            return
        }
        close()
        if (action === "restore") window.doRestore()
        else if (action === "minimize") window.doMinimize()
        else if (action === "maximize") window.doMaximize()
        else if (action === "close") window.doClose()
        else if (action === "next") window.doNext()
        else if (action === "switch") WindowManager.taskListRequested()
    }
    function nudge(dx, dy) {
        var window = target
        if (mode === "move") {
            if (window.minimized)
                window.setIconPosition(window.iconPosition.x + dx, window.iconPosition.y + dy)
            else
                window.applyGeometry(window.x + dx, window.y + dy, window.width, window.height)
        } else {
            window.applyGeometry(window.x, window.y,
                                 Math.max(window.minimumWidth, window.width + dx),
                                 Math.max(window.minimumHeight, window.height + dy))
        }
    }
    function revert() {
        var window = target
        if (window.minimized)
            window.setIconPosition(startGeometry.x, startGeometry.y)
        else
            window.applyGeometry(startGeometry.x, startGeometry.y, startGeometry.width, startGeometry.height)
    }

    anchors.fill: parent
    visible: mode !== ""
    z: 150

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: (wheel) => { wheel.accepted = true }
        cursorShape: menu.mode === "move" || menu.mode === "size" ? Qt.SizeAllCursor : Qt.ArrowCursor
        onPressed: (mouse) => {
            var window = menu.target
            var wasMenu = menu.mode === "menu"
            menu.close()
            // A second click on the icon that owns the menu is a double-click.
            if (wasMenu && window && window.minimized) {
                var anchor = window.iconAnchor()
                if (mouse.x >= anchor.x - 22 && mouse.x < anchor.x + Theme.iconSize + 22
                        && mouse.y >= anchor.y && mouse.y < anchor.y + Theme.iconSpacingY)
                    window.doRestore()
            } else if (wasMenu && window && mouse.button === Qt.LeftButton
                       && Date.now() - menu.openedByMouseAt <= Config.doubleClickSpeed
                       && mouse.x >= menu.boxRect.x && mouse.x < menu.boxRect.x + menu.boxRect.width
                       && mouse.y >= menu.boxRect.y && mouse.y < menu.boxRect.y + menu.boxRect.height) {
                window.doClose()
            }
        }
    }

    PopupMenu {
        id: popup
        visible: menu.mode === "menu"
        onTriggered: (action) => menu.perform(action)
    }

    Keys.onPressed: (event) => {
        if (mode === "menu") {
            var letter = WindowManager.keyLetter(event)
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Alt || event.key === Qt.Key_F10) close()
            else if (event.key === Qt.Key_Up) popup.move(-1)
            else if (event.key === Qt.Key_Down) popup.move(1)
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) popup.activateCurrent()
            else if (letter !== "" && popup.activateMnemonic(letter) === "disabled") close()
        } else if (mode === "move" || mode === "size") {
            var distance = (event.modifiers & Qt.ControlModifier) ? 1 : 8
            if (event.key === Qt.Key_Left) nudge(-distance, 0)
            else if (event.key === Qt.Key_Right) nudge(distance, 0)
            else if (event.key === Qt.Key_Up) nudge(0, -distance)
            else if (event.key === Qt.Key_Down) nudge(0, distance)
            else if (event.key === Qt.Key_Escape) { revert(); close() }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) close()
        }
        event.accepted = true
    }
}
