import QtQuick
import QtQuick.Window
import QtWayland.Compositor
import QtWayland.Compositor.XdgShell

// The compositor: one output showing the desktop, with Program Manager and
// a framed window for every application surface.
WaylandCompositor {
    id: compositor

    socketName: desktopServices.socketName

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
    }

    XdgShell {
        onToplevelCreated: (toplevel, xdgSurface) => {
            clientSurfaces.append({
                shellSurface: xdgSurface,
                startMinimized: programManager.claimMinimized(xdgSurface.surface.client.processId)
            })
        }
    }
    XdgDecorationManagerV1 {
        preferredMode: XdgToplevel.ServerSideDecoration
    }

    WaylandOutput {
        sizeFollowsWindow: true

        window: Window {
            id: screen

            width: startupOptions.width
            height: startupOptions.height
            visibility: startupOptions.fullScreen ? Window.FullScreen : Window.Windowed
            title: "Win31DE"
            color: Theme.desktop

            Binding { target: WindowManager; property: "desktop"; value: desktop }
            Binding { target: WindowManager; property: "overlay"; value: overlay }
            Binding { target: WindowManager; property: "seat"; value: compositor.defaultSeat }
            Binding { target: globalKeys; property: "enabled"; value: WindowManager.modalCount === 0 && !systemMenu.visible }
            Binding { target: globalKeys; property: "switching"; value: switchBox.switching }

            Connections {
                target: globalKeys
                function onSwitchRequested(backwards) {
                    WindowManager.dismissPopups()
                    switchBox.advance(backwards ? -1 : 1)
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
            }
            Connections {
                target: WindowManager
                function onSystemMenuRequested(window, fromKeyboard) {
                    WindowManager.dismissPopups()
                    systemMenu.show(window)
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

            WaylandMouseTracker {
                id: pointer

                anchors.fill: parent
                // Over an application, the application's own cursor is drawn.
                windowSystemCursorEnabled: !clientCursor.visible

                Item {
                    id: desktop
                    anchors.fill: parent

                    MouseArea {
                        anchors.fill: parent
                        onDoubleClicked: WindowManager.taskListRequested()
                    }

                    Repeater {
                        model: WindowManager.windows
                        DesktopIcon {}
                    }

                    ProgramManager { id: programManager }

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

                    Loader {
                        active: startupOptions.gallery
                        sourceComponent: ControlsGallery {
                            Component.onCompleted: Qt.callLater(open)
                        }
                    }
                }

                WaylandCursorItem {
                    id: clientCursor
                    inputEventsEnabled: false
                    x: pointer.mouseX
                    y: pointer.mouseY
                    seat: compositor.defaultSeat
                    visible: surface !== null && WindowManager.clientHover > 0
                }
            }
        }
    }
}
