import QtQuick

// A program item's icon and title inside its group window. Created once per
// item by ProgramManager and re-parented when the item changes group.
Item {
    id: item

    required property int index
    required property int iid
    required property int gid
    required property string name
    required property string icon
    required property real px
    required property real py
    property Item manager: null

    readonly property Item groupWindow: {
        manager.groupsRevision
        return manager.groupWindows[gid] || null
    }
    readonly property bool selected: groupWindow !== null && groupWindow.isActive
                                     && manager.selectedIid === iid

    parent: groupWindow ? groupWindow.itemLayer : null
    visible: groupWindow !== null
    x: Math.round(px - (width - Theme.iconSize) / 2)
    y: Math.round(py)
    width: Theme.iconSpacingX
    height: Theme.iconSize + 3 + caption.height

    AppIcon {
        x: Math.round((item.width - width) / 2)
        source: item.manager.itemIconSource(item.icon)
        kind: item.manager.itemIconKind(item.icon)
    }
    IconTitle {
        id: caption
        x: Math.round((item.width - width) / 2)
        y: Theme.iconSize + 3
        text: item.name
        selected: item.selected
    }

    MouseArea {
        x: Math.round((item.width - Theme.iconSize) / 2) - 2
        width: Theme.iconSize + 4
        height: parent.height
        property point origin
        property bool dragged: false

        onPressed: (mouse) => {
            origin = Qt.point(mouse.x, mouse.y)
            dragged = false
            item.manager.selectItem(item.iid)
        }
        onPositionChanged: (mouse) => {
            if (!pressed)
                return
            if (!dragged && Math.abs(mouse.x - origin.x) + Math.abs(mouse.y - origin.y) < 4)
                return
            dragged = true
            var point = mapToItem(WindowManager.overlay, mouse.x - origin.x + 2, mouse.y - origin.y)
            item.manager.dragMove(item.iid, point)
        }
        onReleased: (mouse) => {
            if (!dragged)
                return
            var point = mapToItem(WindowManager.overlay, mouse.x - origin.x + 2, mouse.y - origin.y)
            item.manager.dragDrop(item.iid, point, (mouse.modifiers & Qt.ControlModifier) !== 0)
        }
        onCanceled: item.manager.dragCancel()
        onDoubleClicked: item.manager.openItem(item.iid)
    }
}
