import QtQuick

// Icon of a minimized program group, at the bottom of the workspace.
Item {
    id: icon

    required property int gid
    required property string name
    required property bool minimized
    required property real ix
    required property real iy
    property Item manager: null

    visible: minimized
    x: Math.round(ix + Theme.iconSize / 2 - width / 2)
    y: Math.round(iy)
    z: 1
    width: Theme.iconSpacingX
    height: Theme.iconSize + 3 + caption.height

    AppIcon {
        x: Math.round((icon.width - width) / 2)
        kind: "group"
    }
    IconTitle {
        id: caption
        x: Math.round((icon.width - width) / 2)
        y: Theme.iconSize + 3
        text: icon.name
        selected: icon.manager.activeGid === icon.gid && icon.manager.active
        background: Theme.appWorkspace
    }

    MouseArea {
        anchors.fill: parent
        property point origin
        property point start
        property bool dragged: false

        onPressed: (mouse) => {
            origin = mapToItem(icon.parent, mouse.x, mouse.y)
            start = Qt.point(icon.ix, icon.iy)
            dragged = false
        }
        onPositionChanged: (mouse) => {
            if (!pressed)
                return
            var point = mapToItem(icon.parent, mouse.x, mouse.y)
            if (!dragged && Math.abs(point.x - origin.x) + Math.abs(point.y - origin.y) < 4)
                return
            dragged = true
            icon.manager.storeGroupIcon(icon.gid, start.x + point.x - origin.x, start.y + point.y - origin.y)
        }
        onClicked: {
            if (dragged)
                return
            icon.manager.activateGroup(icon.gid)
            icon.manager.showGroupMenu(icon.gid)
        }
        onDoubleClicked: icon.manager.restoreGroup(icon.gid)
    }
}
