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
    // A move or resize that the program asked the desktop to carry out,
    // because it draws its own title bar and edges: -1 none, 0 move,
    // otherwise the edges being dragged.
    property int dragEdges: -1
    property point dragPointer
    property rect dragStart
    property bool placed: false
    readonly property real surfaceWidth: surfaceItem.width / WindowManager.uiScale
    readonly property real surfaceHeight: surfaceItem.height / WindowManager.uiScale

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
    function beginDrag(direction) {
        // Clockwise from the top-left corner, as the request numbers them.
        var edgesByDirection = [5, 4, 6, 2, 10, 8, 9, 1]
        endDrag()
        if (!pointerShape.buttonDown || fullScreen || maximized)
            return
        if (direction === 8) {
            dragEdges = 0
        } else if (direction >= 0 && direction < 8 && xwindow.resizable) {
            dragEdges = edgesByDirection[direction]
            resizeEdges = dragEdges
            anchorRight = x + width
            anchorBottom = y + height
        } else {
            return
        }
        dragPointer = Qt.point(WindowManager.pointerX, WindowManager.pointerY)
        dragStart = Qt.rect(x, y, width, height)
    }
    function followDrag() {
        var dx = Math.round(WindowManager.pointerX - dragPointer.x)
        var dy = Math.round(WindowManager.pointerY - dragPointer.y)
        if (dragEdges === 0) {
            x = dragStart.x + dx
            y = dragStart.y + dy
            return
        }
        var newWidth = dragStart.width, newHeight = dragStart.height
        if (dragEdges & 2)
            newWidth = Math.max(minimumWidth, dragStart.width + dx)
        if (dragEdges & 1)
            newWidth = Math.max(minimumWidth, dragStart.width - dx)
        if (dragEdges & 8)
            newHeight = Math.max(minimumHeight, dragStart.height + dy)
        if (dragEdges & 4)
            newHeight = Math.max(minimumHeight, dragStart.height - dy)
        var size = clientSize(newWidth, newHeight)
        xwindow.resize(size.width, size.height)
    }
    function endDrag() {
        if (dragEdges > 0)
            resizeEdges = 0
        dragEdges = -1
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
    width: surfaceWidth + leftInset + rightInset
    height: surfaceHeight + topInset + bottomInset
    visible: !minimized && surfaceWidth > 0
    showCaption: xwindow.decorated
    frameStyle: xwindow.decorated || xwindow.resizable ? "sizable" : "border"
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
    // Once the window has its first size, so the frame has settled.
    function placeOnce() {
        if (placed || !visible)
            return
        placed = true
        WindowManager.keepOnDesktop(client)
    }
    onVisibleChanged: Qt.callLater(placeOnce)
    onTopInsetChanged: syncPosition()
    onLeftInsetChanged: syncPosition()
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
        function onMoveResizeRequested(direction) { client.beginDrag(direction) }
    }
    Connections {
        target: WindowManager
        enabled: client.dragEdges >= 0
        function onPointerXChanged() { client.followDrag() }
        function onPointerYChanged() { client.followDrag() }
    }
    Connections {
        target: pointerShape
        function onButtonDownChanged() {
            if (!pointerShape.buttonDown)
                client.endDrag()
        }
    }

    WaylandQuickItem {
        id: surfaceItem
        // As in ClientWindow. X11 programs draw at the original size, so
        // their pixels are enlarged like the desktop's own.
        transformOrigin: Item.TopLeft
        scale: 1 / WindowManager.uiScale
        smooth: false
        surface: client.xwindow.surface
        focusOnClick: true

        HoverHandler {
            id: hover
            onHoveredChanged: {
                WindowManager.clientHover += hovered ? 1 : -1
                if (hovered)
                    Qt.callLater(surfaceItem.pointerCame)
            }
        }
        function pointerCame() {
            if (hover.hovered)
                desktopServices.pointerEntered(surfaceItem, hover.point.position)
        }
        Component.onDestruction: {
            if (hover.hovered)
                WindowManager.clientHover -= 1
        }

        // XWayland ignores the wheel as Qt's seat sends it, so it is sent
        // another way (see DesktopServices.scroll and XWayland.wheelButtons).
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            cursorShape: undefined
            onWheel: (wheel) => {
                if (xwayland.wheelButtons)
                    xwayland.scroll(wheel.angleDelta.x, wheel.angleDelta.y)
                else
                    desktopServices.scroll(surfaceItem, wheel.angleDelta.x, wheel.angleDelta.y, true)
            }
        }
    }
}
