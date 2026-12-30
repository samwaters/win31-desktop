import QtQuick
import QtWayland.Compositor

// Frame around an X11 application window shown through XWayland. As with
// Wayland windows, the frame follows the size the program draws at.
DesktopWindow {
    id: client

    required property var xwindow
    required property bool startMinimized
    property bool fullScreen: false
    property int resizeEdges: 0
    property real anchorRight: 0
    property real anchorBottom: 0

    function clientSize(frameWidth, frameHeight) {
        return Qt.size(Math.max(1, frameWidth - leftInset - rightInset),
                       Math.max(1, frameHeight - topInset - bottomInset))
    }
    // X11 programs position their menus from where they believe the window
    // is, so every move of the frame is passed on.
    function syncPosition() {
        xwindow.move(x + leftInset, y + topInset)
    }
    function takeFocus() {
        surfaceItem.takeFocus()
        xwindow.activate()
    }
    function applyGeometry(left, top, newWidth, newHeight) {
        x = left
        y = top
        xwindow.setState(maximized, fullScreen)
        var size = clientSize(newWidth, newHeight)
        xwindow.resize(size.width, size.height)
    }
    function requestClose() {
        xwindow.close()
    }
    function endTask() {
        xwindow.kill()
    }
    function setFullScreen(enable) {
        if (enable === fullScreen)
            return
        if (enable) {
            if (!maximized)
                normalGeometry = Qt.rect(x, y, width, height)
            fullScreen = true
            x = -leftInset
            y = -topInset
            xwindow.setState(maximized, true)
            xwindow.resize(WindowManager.desktop.width, WindowManager.desktop.height)
        } else {
            fullScreen = false
            maximized = false
            applyGeometry(normalGeometry.x, normalGeometry.y, normalGeometry.width, normalGeometry.height)
        }
    }

    title: xwindow.title !== "" ? xwindow.title : "Untitled"
    iconSource: desktopServices.iconForApp(xwindow.appId)
    width: surfaceItem.width + leftInset + rightInset
    height: surfaceItem.height + topInset + bottomInset
    visible: !minimized && surfaceItem.width > 0
    customResize: true
    resizable: !fullScreen && xwindow.resizable
    movable: !fullScreen
    maxBox: xwindow.resizable && !xwindow.dialog
    minBox: !xwindow.dialog
    minimumWidth: Math.max(2 * (leftInset + Theme.captionButton + 1) + 40,
                           xwindow.minimumSize.width + leftInset + rightInset)
    minimumHeight: Math.max(0, xwindow.minimumSize.height) + topInset + bottomInset

    onActiveChanged: {
        if (!active)
            xwindow.deactivate()
    }
    onXChanged: syncPosition()
    onYChanged: syncPosition()
    onResizeStarted: (edges) => {
        resizeEdges = edges
        anchorRight = x + width
        anchorBottom = y + height
    }
    onResizeDragged: (edges, geometry) => {
        var size = clientSize(geometry.width, geometry.height)
        xwindow.resize(size.width, size.height)
    }
    onResizeFinished: resizeEdges = 0
    // Keep the opposite edge still while the left or top edge is dragged.
    onWidthChanged: {
        if (resizeEdges & 1)
            x = anchorRight - width
    }
    onHeightChanged: {
        if (resizeEdges & 4)
            y = anchorBottom - height
    }

    Component.onCompleted: {
        var position = WindowManager.nextPlacement()
        x = position.x
        y = position.y
        syncPosition()
        if (startMinimized)
            WindowManager.minimize(client)
    }

    Connections {
        target: client.xwindow
        function onMaximizeRequested(enable) {
            if (enable)
                WindowManager.maximize(client)
            else
                WindowManager.unmaximize(client)
        }
        function onFullScreenRequested(enable) { client.setFullScreen(enable) }
        function onMinimizeRequested() { WindowManager.minimize(client) }
        function onActivateRequested() { WindowManager.switchTo(client) }
    }

    WaylandQuickItem {
        id: surfaceItem
        surface: client.xwindow.surface
        focusOnClick: true

        HoverHandler {
            id: hover
            onHoveredChanged: WindowManager.clientHover += hovered ? 1 : -1
        }
        Component.onDestruction: {
            if (hover.hovered)
                WindowManager.clientHover -= 1
        }
    }
}
