import QtQuick

// Icon standing in for a minimized top-level window.
Item {
    id: icon

    required property var modelData
    readonly property Item window: modelData
    readonly property bool darkDesktop: Theme.desktop.hslLightness < 0.5

    visible: window.minimized
    x: Math.round(window.iconPosition.x + Theme.iconSize / 2 - width / 2)
    y: Math.round(window.iconPosition.y)
    z: 1
    width: Theme.iconSpacingX
    height: Theme.iconSize + 2 + caption.height

    AppIcon {
        x: Math.round((icon.width - width) / 2)
        source: icon.window.iconSource
        kind: icon.window.iconKind
    }
    IconTitle {
        id: caption
        x: Math.round((icon.width - width) / 2)
        y: Theme.iconSize + 2
        text: icon.window.title
        selected: WindowManager.activeWindow === icon.window
        background: Theme.desktop
        color: icon.darkDesktop ? "#ffffff" : "#000000"
    }

    MouseArea {
        anchors.fill: parent
        property point origin
        property point startPosition
        property bool dragged: false

        onPressed: (mouse) => {
            origin = mapToItem(icon.parent, mouse.x, mouse.y)
            startPosition = icon.window.iconPosition
            dragged = false
        }
        onPositionChanged: (mouse) => {
            if (!pressed)
                return
            var point = mapToItem(icon.parent, mouse.x, mouse.y)
            if (!dragged && Math.abs(point.x - origin.x) + Math.abs(point.y - origin.y) < 4)
                return
            dragged = true
            icon.window.iconPosition = Qt.point(startPosition.x + point.x - origin.x,
                                                startPosition.y + point.y - origin.y)
        }
        onClicked: {
            if (dragged)
                return
            WindowManager.activate(icon.window)
            WindowManager.systemMenuRequested(icon.window, false)
        }
        onDoubleClicked: WindowManager.restore(icon.window)
    }
}
