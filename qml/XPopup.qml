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
        onHoveredChanged: WindowManager.clientHover += hovered ? 1 : -1
    }
    Component.onDestruction: {
        if (hover.hovered)
            WindowManager.clientHover -= 1
    }
}
