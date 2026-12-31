import QtQuick
import QtWayland.Compositor

// A menu, tooltip or other self-placing window of an X11 program. It is
// drawn where the program put it, without a frame.
WaylandQuickItem {
    id: popup

    required property var xwindow

    x: xwindow.x
    y: xwindow.y
    surface: xwindow.surface
    transformOrigin: Item.TopLeft
    scale: 1 / WindowManager.uiScale
    smooth: false
    focusOnClick: false

    HoverHandler {
        id: hover
        onHoveredChanged: {
            WindowManager.clientHover += hovered ? 1 : -1
            if (hovered)
                Qt.callLater(popup.pointerCame)
        }
    }
    function pointerCame() {
        if (hover.hovered)
            desktopServices.pointerEntered(popup, hover.point.position)
    }
    Component.onDestruction: {
        if (hover.hovered)
            WindowManager.clientHover -= 1
    }

    // XWayland ignores the wheel as Qt's seat sends it, so it is turned
    // into the button presses X11 programs know (see XWayland.scroll).
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        cursorShape: undefined
        enabled: xwayland.wheelButtons
        onWheel: (wheel) => xwayland.scroll(wheel.angleDelta.x, wheel.angleDelta.y)
    }
}
