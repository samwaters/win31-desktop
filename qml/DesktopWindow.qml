import QtQuick

// A top-level window managed by WindowManager: Program Manager and every
// client application window derive from this.
WindowFrame {
    id: window

    property bool minimized: false
    property rect normalGeometry: Qt.rect(0, 0, 0, 0)
    property point iconPosition: Qt.point(-1, -1)
    property string iconSource: ""       // image URL for the minimized icon
    property string iconKind: "program"  // built-in icon used when iconSource is empty

    // Overridable hooks.
    function takeFocus() {
        forceActiveFocus()
        if (WindowManager.seat)
            desktopServices.releaseKeyboard(WindowManager.seat)
    }
    function applyGeometry(left, top, newWidth, newHeight) {
        x = left
        y = top
        width = newWidth
        height = newHeight
    }
    function requestClose() {}
    function endTask() { requestClose() }

    // Interface shared with document windows, used by the system menu.
    function doRestore() { WindowManager.restore(window) }
    function doMinimize() { WindowManager.minimize(window) }
    function doMaximize() { WindowManager.maximize(window) }
    function doClose() { WindowManager.close(window) }
    function setIconPosition(left, top) { iconPosition = Qt.point(left, top) }
    function menuAnchor() { return null }
    function iconAnchor() {
        return WindowManager.desktop.mapToItem(WindowManager.overlay, iconPosition.x, iconPosition.y)
    }

    active: WindowManager.activeWindow === window && WindowManager.modalCount === 0
    visible: !minimized
    minBox: true
    snapToGrid: true
    maxBox: true

    onActivated: {
        if (WindowManager.activeWindow !== window)
            WindowManager.activate(window)
    }
    onMinimizeRequested: WindowManager.minimize(window)
    onMaximizeRequested: WindowManager.toggleMaximize(window)
    onCloseRequested: WindowManager.close(window)
    onSystemMenuRequested: WindowManager.systemMenuRequested(window, false)

    Component.onCompleted: WindowManager.register(window)
    Component.onDestruction: WindowManager.unregister(window)
}
