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
                desktopServices.scroll(popup, wheel.angleDelta.x, wheel.angleDelta.y, true)
        }
    }
}
