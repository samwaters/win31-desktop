import QtQuick
import QtWayland.Compositor
import QtWayland.Compositor.XdgShell

// Frame around an xdg-shell application window. The frame follows the size
// of the client's surface; resizing asks the client for a new size.
DesktopWindow {
    id: client

    required property var shellSurface
    required property bool startMinimized
    required property int index
    readonly property var toplevel: shellSurface.toplevel
    property bool fullScreen: false
    // Set while the application itself is dragging or resizing its window.
    property bool clientDriven: false
    property int resizeEdges: 0
    property real anchorRight: 0
    property real anchorBottom: 0
    signal surfaceGone(int index)

    function clientSize(frameWidth, frameHeight) {
        return Qt.size(Math.max(1, frameWidth - leftInset - rightInset),
                       Math.max(1, frameHeight - topInset - bottomInset))
    }
    function takeFocus() {
        surfaceItem.takeFocus()
    }
    function applyGeometry(left, top, newWidth, newHeight) {
        clientDriven = false
        x = left
        y = top
        if (maximized)
            toplevel.sendMaximized(clientSize(newWidth, newHeight))
        else
            toplevel.sendUnmaximized(clientSize(newWidth, newHeight))
    }
    function requestClose() {
        toplevel.sendClose()
    }
    function endTask() {
        shellSurface.surface.client.kill()
    }
    // Full screen puts the client area over the whole desktop, frame hidden.
    function setFullScreen(enable) {
        if (enable === fullScreen)
            return
        if (enable) {
            if (!maximized)
                normalGeometry = Qt.rect(x, y, width, height)
            fullScreen = true
            x = -leftInset
            y = -topInset
            toplevel.sendFullscreen(Qt.size(WindowManager.desktop.width, WindowManager.desktop.height))
        } else {
            fullScreen = false
            maximized = false
            applyGeometry(normalGeometry.x, normalGeometry.y, normalGeometry.width, normalGeometry.height)
        }
    }

    title: toplevel && toplevel.title !== "" ? toplevel.title : "Untitled"
    iconSource: toplevel ? desktopServices.iconForApp(toplevel.appId) : ""
    width: surfaceItem.width + leftInset + rightInset
    height: surfaceItem.height + topInset + bottomInset
    visible: !minimized && surfaceItem.width > 0
    customResize: true
    resizable: !fullScreen
    movable: !fullScreen
    clipContent: false              // the client's menus may extend past the frame

    onActivated: clientDriven = false
    onXChanged: {
        if (!clientDriven)
            moveProxy.x = x
    }
    onYChanged: {
        if (!clientDriven)
            moveProxy.y = y
    }
    onResizeStarted: (edges) => {
        resizeEdges = edges
        anchorRight = x + width
        anchorBottom = y + height
    }
    onResizeDragged: (edges, geometry) => toplevel.sendResizing(clientSize(geometry.width, geometry.height))
    onResizeFinished: {
        resizeEdges = 0
        toplevel.sendUnmaximized(Qt.size(surfaceItem.width, surfaceItem.height))
    }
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
        // Marking every edge as tiled makes clients that draw their own frame
        // leave out its shadow and rounded corners.
        toplevel.sendConfigure(Qt.size(0, 0), [XdgToplevel.TiledLeftState, XdgToplevel.TiledRightState,
                                               XdgToplevel.TiledTopState, XdgToplevel.TiledBottomState])
        if (startMinimized)
            WindowManager.minimize(client)
    }

    Connections {
        target: client.toplevel
        function onStartMove() { client.clientDriven = true }
        function onStartResize() { client.clientDriven = true }
        function onSetMaximized() { WindowManager.maximize(client) }
        function onUnsetMaximized() { WindowManager.unmaximize(client) }
        function onSetMinimized() { WindowManager.minimize(client) }
        function onSetFullscreen() { client.setFullScreen(true) }
        function onUnsetFullscreen() { client.setFullScreen(false) }
    }

    // Qt moves `moveItem` for a drag the application starts, but also when a
    // window is maximized or restored. This stand-in passes on only the former.
    Item {
        id: moveProxy
        visible: false
        onXChanged: {
            if (client.clientDriven)
                client.x = x
        }
        onYChanged: {
            if (client.clientDriven)
                client.y = y
        }
    }

    ShellSurfaceItem {
        id: surfaceItem
        shellSurface: client.shellSurface
        moveItem: moveProxy
        focusOnClick: true
        autoCreatePopupItems: true
        onSurfaceDestroyed: client.surfaceGone(client.index)

        HoverHandler {
            id: hover
            onHoveredChanged: WindowManager.clientHover += hovered ? 1 : -1
        }
        // A window closed under the pointer never reports the pointer leaving.
        Component.onDestruction: {
            if (hover.hovered)
                WindowManager.clientHover -= 1
        }
    }
}
