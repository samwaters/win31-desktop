pragma Singleton
import QtQuick

// Top-level window bookkeeping: which windows exist, which one is active,
// stacking order, minimize / maximize, and the Task List arrangements.
QtObject {
    id: manager

    property Item desktop: null      // area the windows live in
    property Item overlay: null      // layer above the windows for menus and dialogs
    property var seat: null          // Wayland seat, to drop client keyboard focus
    property var windows: []
    property Item activeWindow: null
    property int nextOrder: 10
    property int modalCount: 0
    property Item saver: null        // the screen saver
    property int placementCount: 0
    property int clientHover: 0      // client surfaces under the pointer
    property int uiScale: 1          // magnification of the whole desktop
    property real pointerX: 0        // where the pointer is on the desktop
    property real pointerY: 0
    property bool busy: false        // a program is starting: show the hourglass
    property Timer busyTimer: Timer {
        interval: 4000
        onTriggered: manager.busy = false
    }

    signal systemMenuRequested(Item window, bool fromKeyboard)
    signal taskListRequested()
    signal dismissPopups()

    function register(window) {
        windows = windows.concat([window])
        activate(window)
        busy = false
    }
    // Shows the hourglass until the program's window arrives, or gives up.
    function showBusy() {
        busy = true
        busyTimer.restart()
    }
    // After the desktop changes size: keeps maximized windows filling it,
    // and every other window and icon within reach.
    function fitToDesktop() {
        if (!desktop || desktop.width <= 0 || desktop.height <= 0)
            return
        var parked = false
        for (var i = 0; i < windows.length; ++i) {
            var window = windows[i]
            if (window.minimized) {
                parked = true
            } else if (window.maximized) {
                var hidden = window.lineOffset
                window.applyGeometry(-hidden, -hidden, desktop.width + 2 * hidden, desktop.height + 2 * hidden)
            } else {
                var left = Math.max(0, Math.min(window.x, desktop.width - Math.min(window.width, 120)))
                var top = Math.max(0, Math.min(window.y, desktop.height - Theme.captionHeight - Theme.sizeBorder))
                if (left !== window.x || top !== window.y)
                    window.applyGeometry(left, top, window.width, window.height)
            }
        }
        if (parked)
            arrangeIcons()
    }
    function unregister(window) {
        windows = windows.filter(function (entry) { return entry !== window })
        if (activeWindow === window) {
            activeWindow = null
            activateTopmost()
        }
    }

    // The letter or digit a key press stands for in a menu or dialog, in
    // lower case, whether or not Alt is held; "" for any other key.
    function keyLetter(event) {
        if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z)
            return String.fromCharCode(event.key).toLowerCase()
        if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9)
            return String.fromCharCode(event.key)
        if (event.text.length === 1 && event.text > " ")
            return event.text.toLowerCase()
        return ""
    }

    // Front-most first.
    function ordered() {
        return windows.slice().sort(function (a, b) { return b.z - a.z })
    }
    function activate(window) {
        if (!window)
            return
        activeWindow = window
        window.z = nextOrder++
        window.takeFocus()
    }
    // Gives the keyboard back to the active window after a menu or dialog.
    function refocus() {
        if (modalCount === 0 && activeWindow)
            activeWindow.takeFocus()
    }
    function activateTopmost() {
        var list = ordered()
        for (var i = 0; i < list.length; ++i) {
            if (!list[i].minimized) {
                activate(list[i])
                return
            }
        }
        if (list.length > 0)
            activate(list[0])
    }
    function switchTo(window) {
        if (!window)
            return
        if (window.minimized)
            window.minimized = false
        activate(window)
    }
    // Sends the active window to the back and activates the next one.
    function cycle() {
        var list = ordered()
        if (list.length < 2)
            return
        var lowest = list[list.length - 1].z
        list[0].z = lowest - 1
        switchTo(list[1])
    }

    function minimize(window) {
        if (!window || window.minimized)
            return
        if (window.iconPosition.x < 0)
            window.iconPosition = parkPosition(window)
        window.minimized = true
        if (activeWindow === window)
            activateTopmost()
    }
    function maximize(window) {
        if (!window || window.maximized || !desktop)
            return
        window.normalGeometry = Qt.rect(window.x, window.y, window.width, window.height)
        window.maximized = true
        var hidden = window.lineOffset
        window.applyGeometry(-hidden, -hidden, desktop.width + 2 * hidden, desktop.height + 2 * hidden)
    }
    function unmaximize(window) {
        if (!window || !window.maximized)
            return
        window.maximized = false
        var normal = window.normalGeometry
        window.applyGeometry(normal.x, normal.y, normal.width, normal.height)
    }
    function toggleMaximize(window) {
        if (window.maximized)
            unmaximize(window)
        else
            maximize(window)
    }
    function restore(window) {
        if (!window)
            return
        if (window.minimized)
            window.minimized = false
        else
            unmaximize(window)
        activate(window)
    }
    function close(window) {
        if (window)
            window.requestClose()
    }

    // Minimized windows park in a grid that fills from the bottom-left.
    function iconRect(window) {
        return Qt.rect(window.iconPosition.x + Theme.iconSize / 2 - Theme.iconSpacingX / 2,
                       window.iconPosition.y, Theme.iconSpacingX, Theme.iconSpacingY)
    }
    function parkPosition(window) {
        var columns = Math.max(1, Math.floor(desktop.width / Theme.iconSpacingX))
        for (var slot = 0; slot < 1000; ++slot) {
            var left = (slot % columns) * Theme.iconSpacingX
            var top = desktop.height - Theme.iconSpacingY * (Math.floor(slot / columns) + 1)
            var free = true
            for (var i = 0; i < windows.length && free; ++i) {
                var other = windows[i]
                if (other === window || !other.minimized || other.iconPosition.x < 0)
                    continue
                var taken = iconRect(other)
                free = !(taken.x < left + Theme.iconSpacingX && taken.x + taken.width > left
                         && taken.y < top + Theme.iconSpacingY && taken.y + taken.height > top)
            }
            if (free)
                return Qt.point(left + Theme.iconSpacingX / 2 - Theme.iconSize / 2, top)
        }
        return Qt.point(0, 0)
    }
    function arrangeIcons() {
        var minimized = windows.filter(function (entry) { return entry.minimized })
        for (var i = 0; i < minimized.length; ++i)
            minimized[i].iconPosition = Qt.point(-1, -1)
        for (var j = 0; j < minimized.length; ++j)
            minimized[j].iconPosition = parkPosition(minimized[j])
    }

    function openWindows() {
        return ordered().filter(function (entry) { return !entry.minimized }).reverse()
    }
    function workHeight() {
        var anyIcons = windows.some(function (entry) { return entry.minimized })
        return desktop.height - (anyIcons ? Theme.iconSpacingY : 0)
    }
    function cascade() {
        var list = openWindows()
        var stepSize = Theme.captionHeight + Theme.sizeBorder
        var width = Math.round(desktop.width * 0.72)
        var height = Math.round(workHeight() * 0.72)
        var perRun = Math.max(1, Math.floor((workHeight() - height) / stepSize) + 1)
        for (var i = 0; i < list.length; ++i) {
            var window = list[i]
            if (window.maximized)
                window.maximized = false
            var offset = (i % perRun) * stepSize
            window.applyGeometry(offset, offset, width, height)
        }
    }
    function tile() {
        var list = openWindows()
        if (list.length === 0)
            return
        var columns = Math.ceil(Math.sqrt(list.length))
        var index = 0
        for (var column = 0; column < columns; ++column) {
            // Later columns take the remainder, so every window gets a cell.
            var rows = Math.ceil((list.length - index) / (columns - column))
            var left = Math.round(desktop.width * column / columns)
            var right = Math.round(desktop.width * (column + 1) / columns)
            for (var row = 0; row < rows; ++row) {
                var window = list[index++]
                if (window.maximized)
                    window.maximized = false
                var top = Math.round(workHeight() * row / rows)
                var bottom = Math.round(workHeight() * (row + 1) / rows)
                window.applyGeometry(left, top, right - left, bottom - top)
            }
        }
    }

    // Default position for a new window: a short diagonal run.
    // Brings a newly shown window back from beyond the right or bottom edge.
    // One larger than the desktop is asked to fit; it may have a minimum
    // size that does not.
    function keepOnDesktop(window) {
        if (!desktop || window.maximized)
            return
        var fitWidth = Math.min(window.width, desktop.width)
        var fitHeight = Math.min(window.height, desktop.height)
        var left = Math.min(window.x, Math.max(0, desktop.width - fitWidth))
        var top = Math.min(window.y, Math.max(0, desktop.height - fitHeight))
        if (fitWidth !== window.width || fitHeight !== window.height) {
            window.applyGeometry(left, top, fitWidth, fitHeight)
        } else {
            window.x = left
            window.y = top
        }
    }
    function nextPlacement() {
        var slot = placementCount++ % 8
        var stepSize = Theme.captionHeight + Theme.sizeBorder
        return Qt.point(120 + slot * stepSize, 70 + slot * stepSize)
    }
}
