import QtQuick
import QtQuick.Window
import QtWayland.Compositor
import QtWayland.Compositor.XdgShell
import Win31DE

// The compositor: one output showing the desktop, with Program Manager and
// a framed window for every application surface.
WaylandCompositor {
    id: compositor

    socketName: desktopServices.socketName

    // The pointer as the desktop draws it: one of its own pictures, or the
    // cursor file chosen in its place in Control Panel.
    component PointerPicture: Item {
        PixelGlyph {
            width: implicitWidth
            height: implicitHeight
            visible: pointerShape.source === ""
            rows: pointerShape.rows
            colors: ({ "#": "#000000", "W": "#ffffff" })
        }
        Image {
            visible: pointerShape.source !== ""
            source: pointerShape.source
            smooth: false
        }
    }

    ListModel { id: clientSurfaces }
    ListModel { id: xWindows }
    ListModel { id: xPopups }

    function forget(model, window) {
        for (var i = 0; i < model.count; ++i) {
            if (model.get(i).xwindow === window) {
                model.remove(i)
                return
            }
        }
    }

    onCreatedChanged: {
        if (created) {
            decorations.start(compositor)
            clientKeyboards.start(compositor)
            desktopServices.announceEnvironment()
            // The password store that was picked runs from the start, for
            // the programs that save their passwords in it.
            keychain.start()
        }
        if (created && startupOptions.xwayland)
            xwayland.start(compositor)
    }

    Connections {
        target: xwayland
        function onWindowAdded(window) {
            xWindows.append({ xwindow: window, startMinimized: programManager.claimMinimized(window.processId) })
        }
        function onPopupAdded(window) { xPopups.append({ xwindow: window }) }
        function onWindowRemoved(window) {
            compositor.forget(xWindows, window)
            compositor.forget(xPopups, window)
        }
        function onStartingChanged() { output.announce() }
    }

    XdgShell {
        onToplevelCreated: (toplevel, xdgSurface) => {
            clientSurfaces.append({
                shellSurface: xdgSurface,
                startMinimized: programManager.claimMinimized(xdgSurface.surface.client.processId)
            })
        }
        // A menu belongs to the window it was opened from; a sub-menu is
        // looked after by the menu above it.
        onPopupCreated: (popup, xdgSurface) => {
            var list = WindowManager.windows
            for (var i = 0; i < list.length; ++i) {
                if (list[i].shellSurface === popup.parentXdgSurface) {
                    list[i].addPopup(xdgSurface)
                    return
                }
            }
        }
    }
    XdgDecorationManagerV1 {
        preferredMode: XdgToplevel.ServerSideDecoration
    }

    XdgOutputManagerV1 {
    WaylandOutput {
        id: output

        // XWayland takes its screen size from the logical size below, but
        // only reads it when the output itself next reports a change, which
        // Qt does not send after it. Changing the model name makes it.
        property int announcements: 0
        function announce() { announcements += 1 }

        sizeFollowsWindow: true
        // Applications draw at the same magnification as the desktop.
        scaleFactor: screen.uiScale
        physicalSize: Qt.size(Math.round(scene.width * 25.4 / 96), Math.round(scene.height * 25.4 / 96))
        manufacturer: "Win31DE"
        model: "Screen " + announcements

        XdgOutputV1 {
            name: "WIN31DE-1"
            logicalPosition: Qt.point(0, 0)
            logicalSize: Qt.size(scene.width, scene.height)
        }

        window: Window {
            id: screen

            // The desktop is laid out in original-size pixels and magnified
            // as a whole, never so far that less than a VGA screen is left.
            readonly property int largestScale: Math.max(1, Math.min(Math.floor(width / 640), Math.floor(height / 480)))
            readonly property int uiScale: Math.max(1, Math.min(displayScale.scale, largestScale))

            width: startupOptions.width
            height: startupOptions.height
            visibility: startupOptions.fullScreen ? Window.FullScreen : Window.Windowed
            title: "Win31DE"
            color: Theme.desktop

            Binding { target: WindowManager; property: "desktop"; value: desktop }
            Binding { target: WindowManager; property: "overlay"; value: overlay }
            Binding { target: WindowManager; property: "seat"; value: compositor.defaultSeat }
            Binding { target: WindowManager; property: "uiScale"; value: screen.uiScale }
            // Applications repeat held keys themselves, at the rate set in
            // Control Panel.
            Binding {
                target: scene.seatKeyboard
                when: scene.seatKeyboard !== null
                property: "repeatRate"
                value: Math.max(1, Math.round(Config.repeatRate))
            }
            Binding {
                target: scene.seatKeyboard
                when: scene.seatKeyboard !== null
                property: "repeatDelay"
                value: Config.repeatDelay
            }
            Binding { target: WindowManager; property: "pointerX"; value: pointer.mouseX }
            Binding { target: WindowManager; property: "pointerY"; value: pointer.mouseY }
            Binding { target: globalKeys; property: "enabled"; value: WindowManager.modalCount === 0 && !systemMenu.visible }
            Binding { target: globalKeys; property: "switching"; value: switchBox.switching }

            // Only present in the login session (see SeatInput).
            Connections {
                target: seatInput
                function onLeavingSession() { WindowManager.dismissPopups() }
            }

            Connections {
                target: globalKeys
                function onSwitchRequested(backwards) {
                    WindowManager.dismissPopups()
                    switchBox.advance(backwards ? -1 : 1)
                    // Without fast switching there is no box to choose
                    // from: each press goes straight to the next window.
                    if (!Config.coolSwitch)
                        switchBox.commit()
                }
                function onSwitchCommitted() { switchBox.commit() }
                function onSwitchCancelled() { switchBox.cancel() }
                function onCycleRequested() {
                    WindowManager.dismissPopups()
                    WindowManager.cycle()
                }
                function onTaskListRequested() { WindowManager.taskListRequested() }
                function onCloseRequested() { WindowManager.close(WindowManager.activeWindow) }
                function onSystemMenuRequested() {
                    if (WindowManager.activeWindow)
                        WindowManager.systemMenuRequested(WindowManager.activeWindow, true)
                }
                function onScaleStepRequested(delta) {
                    // Stepping up from the largest size that fits does nothing.
                    if (delta < 0 || screen.uiScale < screen.largestScale)
                        displayScale.step(screen.uiScale + delta - displayScale.scale)
                }
                function onScaleResetRequested() { displayScale.reset() }
            }
            Binding {
                target: pointerShape
                property: "forcedShape"
                value: systemMenu.mode === "move" || systemMenu.mode === "size" ? Qt.SizeAllCursor
                     : WindowManager.busy ? Qt.WaitCursor : -1
            }
            Connections {
                target: WindowManager
                function onSystemMenuRequested(window, fromKeyboard) {
                    WindowManager.dismissPopups()
                    systemMenu.show(window, fromKeyboard)
                }
                function onTaskListRequested() {
                    WindowManager.dismissPopups()
                    if (!taskList.isOpen)
                        taskList.show()
                }
            }
            Connections {
                target: desktopServices
                function onLaunchFailed(message) {
                    errorBox.ask("Application Execution Error", message, ["OK"], null)
                }
            }

            Item {
            id: scene

            width: Math.floor(screen.width / screen.uiScale)
            height: Math.floor(screen.height / screen.uiScale)
            scale: screen.uiScale
            transformOrigin: Item.TopLeft
            onWidthChanged: Qt.callLater(scene.resized)
            property Item controlPanel: null
            readonly property QtObject seatKeyboard: (compositor.defaultSeat && compositor.defaultSeat.keyboard) || null
            function openControlPanel() {
                if (controlPanel === null) {
                    controlPanel = controlPanelComponent.createObject(desktop)
                    WindowManager.keepOnDesktop(controlPanel)
                } else if (controlPanel.minimized) {
                    WindowManager.restore(controlPanel)
                    return
                }
                WindowManager.activate(controlPanel)
            }
            onHeightChanged: Qt.callLater(scene.resized)
            function resized() {
                WindowManager.fitToDesktop()
                output.announce()
            }

            WaylandMouseTracker {
                id: pointer

                anchors.fill: parent
                windowSystemCursorEnabled: true

                Item {
                    id: desktop
                    anchors.fill: parent

                    // The desktop: its colour, then the pattern, then the
                    // wallpaper, either in the middle or repeated from the
                    // top left corner.
                    Image {
                        anchors.fill: parent
                        visible: Config.hasPattern
                        fillMode: Image.Tile
                        horizontalAlignment: Image.AlignLeft
                        verticalAlignment: Image.AlignTop
                        smooth: false
                        source: Config.hasPattern ? Config.patternSource : ""
                    }
                    Image {
                        id: wallpaper
                        readonly property string file: Config.wallpaper === "(None)" ? "" : settings.wallpaperUrl(Config.wallpaper)
                        visible: file !== "" && status === Image.Ready
                        x: Config.tileWallpaper ? 0 : Math.floor((parent.width - width) / 2)
                        y: Config.tileWallpaper ? 0 : Math.floor((parent.height - height) / 2)
                        width: Config.tileWallpaper ? parent.width : implicitWidth
                        height: Config.tileWallpaper ? parent.height : implicitHeight
                        fillMode: Config.tileWallpaper ? Image.Tile : Image.Pad
                        horizontalAlignment: Image.AlignLeft
                        verticalAlignment: Image.AlignTop
                        smooth: false
                        cache: false
                        source: file
                    }
                    MouseArea {
                        anchors.fill: parent
                        onDoubleClicked: WindowManager.taskListRequested()
                    }

                    Repeater {
                        model: WindowManager.windows
                        DesktopIcon {}
                    }

                    // Before Program Manager, which is then the one in front.
                    // The first to park its icon is the last one listed.
                    KeychainWindow {}
                    DrivesWindow {}
                    NetworkWindow {}
                    ProgramManager {
                        id: programManager
                        onControlPanelRequested: scene.openControlPanel()
                    }
                    Component {
                        id: controlPanelComponent
                        ControlPanel {
                            onRestartRequested: programManager.endSession("logout")
                            onExited: {
                                scene.controlPanel = null
                                destroy()
                            }
                        }
                    }

                    Repeater {
                        model: clientSurfaces
                        ClientWindow {
                            onSurfaceGone: (index) => clientSurfaces.remove(index)
                        }
                    }
                    Repeater {
                        model: xWindows
                        XClientWindow {}
                    }
                }

                // Menus and tooltips of X11 programs, above every window.
                Item {
                    anchors.fill: parent

                    Repeater {
                        model: xPopups
                        XPopup {}
                    }
                }

                Item {
                    id: overlay
                    anchors.fill: parent

                    SystemMenu {
                        id: systemMenu
                        onDismissed: WindowManager.refocus()
                    }
                    SwitchBox { id: switchBox }
                    TaskList { id: taskList }
                    MessageDialog { id: errorBox }
                    ScreenSaver { id: screenSaver }
                    Binding { target: WindowManager; property: "saver"; value: screenSaver }

                    Loader {
                        active: startupOptions.gallery
                        sourceComponent: ControlsGallery {
                            Component.onCompleted: Qt.callLater(open)
                        }
                    }
                }

                // Over an application, the application's own pointer is drawn.
                // Qt sizes application surfaces in screen pixels, hence the
                // reduction back to desktop units.
                Item {
                    x: pointer.mouseX
                    y: pointer.mouseY
                    scale: 1 / screen.uiScale
                    transformOrigin: Item.TopLeft

                    WaylandCursorItem {
                        id: clientCursor
                        inputEventsEnabled: false
                        seat: compositor.defaultSeat
                        visible: surface !== null && WindowManager.clientHover > 0 && !screenSaver.running
                    }
                }
                // Everywhere else the desktop draws the pointer itself, so it
                // does not depend on the graphics driver providing one.
                Item {
                    id: pointerPicture

                    readonly property bool shown: !clientCursor.visible && !screenSaver.running
                                                  && (startupOptions.fullScreen || pointer.containsMouse)
                    // Mouse Trails: the places the pointer has just been,
                    // oldest first, each dropped a moment after it is noted.
                    property var trail: []

                    function note() {
                        if (!Config.mouseTrails || !shown) {
                            if (trail.length > 0)
                                trail = []
                            return
                        }
                        var last = trail.length > 0 ? trail[trail.length - 1] : null
                        if (last && Math.abs(last.x - pointer.mouseX) + Math.abs(last.y - pointer.mouseY) < 8)
                            return
                        var next = trail.concat([{ x: pointer.mouseX, y: pointer.mouseY }])
                        if (next.length > 7)
                            next.shift()
                        trail = next
                    }

                    Connections {
                        target: pointer
                        function onMouseXChanged() { pointerPicture.note() }
                        function onMouseYChanged() { pointerPicture.note() }
                    }
                    Timer {
                        interval: 40
                        repeat: true
                        running: pointerPicture.trail.length > 0
                        onTriggered: pointerPicture.trail = pointerPicture.trail.slice(1)
                    }
                    Repeater {
                        model: pointerPicture.trail
                        PointerPicture {
                            required property var modelData
                            x: modelData.x - pointerShape.hotX
                            y: modelData.y - pointerShape.hotY
                            visible: pointerPicture.shown
                        }
                    }
                    PointerPicture {
                        x: pointer.mouseX - pointerShape.hotX
                        y: pointer.mouseY - pointerShape.hotY
                        visible: pointerPicture.shown
                    }
                }
            }
            }
        }
    }
    }
}
