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
    // The part of the surface that is the window. A program that draws its
    // own frame puts a shadow around it, which is left out.
    readonly property rect geometry: shellSurface.windowGeometry
    readonly property real surfaceWidth: geometry.width > 0 ? geometry.width
                                                            : surfaceItem.width / WindowManager.uiScale
    readonly property real surfaceHeight: geometry.height > 0 ? geometry.height
                                                              : surfaceItem.height / WindowManager.uiScale

    // Who draws the title bar. A program can say so in either of two ways;
    // one that says nothing but has put a shadow around its window is
    // drawing its own as well.
    property int kdeMode: 0             // Decorations.Mode
    property bool xdgOffered: false     // the program has taken up the xdg offer
    property bool shadowSeen: false
    readonly property bool xdgServerSide: toplevel
                                          && toplevel.decorationMode === XdgToplevel.ServerSideDecoration
    readonly property bool selfDecorated: (kdeMode === 2 || xdgServerSide) ? false
                                        : (kdeMode === 1 || xdgOffered || shadowSeen)
    signal surfaceGone(int index)

    // Menus and other pop-ups of the window. They sit outside the cropped
    // window area, so they can reach past the frame.
    function addPopup(xdgSurface) {
        popupComponent.createObject(popupLayer, { shellSurface: xdgSurface })
    }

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
    width: surfaceWidth + leftInset + rightInset
    height: surfaceHeight + topInset + bottomInset
    visible: !minimized && surfaceWidth > 0
    customResize: true
    resizable: !fullScreen
    movable: !fullScreen
    clipContent: false              // the client's menus may extend past the frame
    showCaption: !selfDecorated

    property bool placed: false
    // Once the window has its first size, so the frame has settled.
    function placeOnce() {
        if (placed || !visible)
            return
        placed = true
        WindowManager.keepOnDesktop(client)
    }
    onVisibleChanged: Qt.callLater(placeOnce)

    onXdgServerSideChanged: {
        if (xdgServerSide)
            xdgOffered = true
    }
    onGeometryChanged: {
        if (geometry.x > 0 || geometry.y > 0)
            shadowSeen = true
    }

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
        toplevel.sendUnmaximized(Qt.size(surfaceWidth, surfaceHeight))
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
        kdeMode = decorations.mode(shellSurface.surface)
        if (xdgServerSide)
            xdgOffered = true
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
        target: decorations
        function onModeChanged(surface) {
            if (surface === client.shellSurface.surface)
                client.kdeMode = decorations.mode(surface)
        }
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

    Item {
        width: client.surfaceWidth
        height: client.surfaceHeight
        clip: true

        ShellSurfaceItem {
            id: surfaceItem
            x: -client.geometry.x
            y: -client.geometry.y
            // Qt sizes a surface item in screen pixels; the frame works in
            // desktop units, so the item is reduced by the magnification.
            transformOrigin: Item.TopLeft
            scale: 1 / WindowManager.uiScale
            shellSurface: client.shellSurface
            moveItem: moveProxy
            focusOnClick: true
            autoCreatePopupItems: false
            onSurfaceDestroyed: client.surfaceGone(client.index)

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
            // A window closed under the pointer never reports the pointer leaving.
            Component.onDestruction: {
                if (hover.hovered)
                    WindowManager.clientHover -= 1
            }
        }
    }

    // Stands where the surface does, so pop-ups are placed as the program asked.
    Item {
        id: popupLayer
        x: -client.geometry.x
        y: -client.geometry.y
        transformOrigin: Item.TopLeft
        scale: 1 / WindowManager.uiScale
    }

    Component {
        id: popupComponent

        ShellSurfaceItem {
            id: popupItem
            autoCreatePopupItems: true      // for its own sub-menus
            onSurfaceDestroyed: destroy()

            HoverHandler {
                id: popupHover
                onHoveredChanged: {
                    WindowManager.clientHover += hovered ? 1 : -1
                    if (hovered)
                        Qt.callLater(popupItem.pointerCame)
                }
            }
            function pointerCame() {
                if (popupHover.hovered)
                    desktopServices.pointerEntered(popupItem, popupHover.point.position)
            }
            Component.onDestruction: {
                if (popupHover.hovered)
                    WindowManager.clientHover -= 1
            }
        }
    }
}
