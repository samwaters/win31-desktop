import QtQuick

// Icon standing in for a minimized top-level window.
Item {
    id: icon

    required property var modelData
    readonly property Item window: modelData
    // White lettering on a dark desktop, and on any pattern.
    readonly property bool darkDesktop: Config.hasPattern
                                        || (Theme.desktop.r + Theme.desktop.g + Theme.desktop.b) * 255 <= 381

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
    // An unselected title stands on the desktop's own pattern.
    Item {
        visible: Config.hasPattern && !caption.selected
        x: caption.x
        y: caption.y
        width: caption.width
        height: caption.height
        clip: true

        Image {
            x: -((icon.x + caption.x) % 8 + 8) % 8
            y: -((icon.y + caption.y) % 8 + 8) % 8
            width: parent.width + 8
            height: parent.height + 8
            fillMode: Image.Tile
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignTop
            smooth: false
            source: Config.hasPattern ? Config.patternSource : ""
        }
    }
    IconTitle {
        id: caption
        x: Math.round((icon.width - width) / 2)
        y: Theme.iconSize + 2
        text: icon.window.title
        selected: WindowManager.activeWindow === icon.window
        background: Config.hasPattern ? "transparent" : Theme.desktop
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
