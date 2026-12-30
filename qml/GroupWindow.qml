import QtQuick

// A program group's document window inside Program Manager. Its program
// items are parented into `itemLayer` by ProgramManager.
WindowFrame {
    id: group

    required property int index
    required property int gid
    required property string name
    required property bool minimized
    required property int order
    required property real gx
    required property real gy
    required property real gw
    required property real gh
    required property real ix
    required property real iy
    property Item manager: null

    readonly property bool isActive: manager.activeGid === gid
    readonly property Item itemLayer: flick.contentItem
    readonly property int viewWidth: flick.width
    readonly property int viewHeight: flick.height
    readonly property point iconPosition: Qt.point(ix, iy)

    readonly property size extent: {
        manager.revision
        return manager.extent(gid)
    }
    readonly property int bar: Theme.scrollBarSize
    readonly property bool needHorizontal: extent.width > clientItem.width - (extent.height > clientItem.height ? bar - 1 : 0)
    readonly property bool needVertical: extent.height > clientItem.height - (needHorizontal ? bar - 1 : 0)

    function applyGeometry(left, top, newWidth, newHeight) {
        x = left
        y = top
        width = newWidth
        height = newHeight
        if (!maximized)
            manager.storeGroupGeometry(gid, x, y, width, height)
    }
    // Fills the workspace when maximized, otherwise uses the stored geometry.
    function layout() {
        if (maximized) {
            x = -leftInset
            y = -topInset
            width = manager.workspace.width + leftInset + rightInset
            height = manager.workspace.height + topInset + bottomInset
        } else {
            x = gx
            y = gy
            width = gw
            height = gh
        }
    }
    function ensureVisible(left, top, right, bottom) {
        if (left < flick.contentX)
            flick.contentX = Math.max(0, left)
        else if (right > flick.contentX + flick.width)
            flick.contentX = right - flick.width
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top)
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = bottom - flick.height
    }
    function doRestore() { manager.restoreGroup(gid) }
    function doMinimize() { manager.minimizeGroup(gid) }
    function doMaximize() { manager.maximizeGroup(gid) }
    function doClose() { manager.minimizeGroup(gid) }
    function doNext() { manager.nextGroup(1) }
    function iconAnchor() {
        return manager.workspace.mapToItem(WindowManager.overlay, iconPosition.x, iconPosition.y)
    }
    function setIconPosition(left, top) { manager.storeGroupIcon(gid, left, top) }
    // Where the system menu drops from when the caption is not on screen.
    function menuAnchor() { return maximized ? manager.childMenuAnchor() : null }

    title: name
    mdiChild: true
    minBox: true
    maxBox: true
    active: isActive && manager.active
    maximized: manager.childMaximized && isActive
    visible: !minimized
    z: order
    minimumHeight: topInset + bottomInset + 20

    onActivated: manager.activateGroup(gid)
    onMinimizeRequested: doMinimize()
    onMaximizeRequested: {
        if (maximized)
            doRestore()
        else
            doMaximize()
    }
    onCloseRequested: doClose()
    onSystemMenuRequested: WindowManager.systemMenuRequested(group, false)
    onMoveFinished: manager.storeGroupGeometry(gid, x, y, width, height)
    onResizeFinished: {
        manager.storeGroupGeometry(gid, x, y, width, height)
        manager.groupResized(gid)
    }
    onMaximizedChanged: layout()
    Component.onCompleted: {
        layout()
        manager.registerGroupWindow(gid, group)
    }
    Component.onDestruction: manager.registerGroupWindow(gid, null)

    Connections {
        target: group.manager.workspace
        function onWidthChanged() { if (group.maximized) group.layout() }
        function onHeightChanged() { if (group.maximized) group.layout() }
    }

    Flickable {
        id: flick
        width: parent.width - (group.needVertical ? group.bar - 1 : 0)
        height: parent.height - (group.needHorizontal ? group.bar - 1 : 0)
        contentWidth: Math.max(width, group.extent.width)
        contentHeight: Math.max(height, group.extent.height)
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        // A shrinking group must not leave the view scrolled past its end.
        onContentWidthChanged: contentX = Math.max(0, Math.min(contentX, contentWidth - width))
        onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
    }
    MouseArea {
        anchors.fill: flick
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => vertical.scrollBy(wheel.angleDelta.y > 0 ? -Theme.iconSpacingY : Theme.iconSpacingY)
    }

    ScrollBar {
        id: vertical
        visible: group.needVertical
        flickable: flick
        x: parent.width - width + 1
        y: -1
        height: parent.height + 2 - (group.needHorizontal ? group.bar - 1 : 0)
        step: Math.round(Theme.iconSpacingY / 2)
    }
    ScrollBar {
        id: horizontal
        visible: group.needHorizontal
        flickable: flick
        vertical: false
        x: -1
        y: parent.height - height + 1
        width: parent.width + 2 - (group.needVertical ? group.bar - 1 : 0)
        step: Math.round(Theme.iconSpacingX / 2)
    }
    Rectangle {
        visible: group.needVertical && group.needHorizontal
        x: parent.width - group.bar + 2
        y: parent.height - group.bar + 2
        width: group.bar - 1
        height: group.bar - 1
        color: Theme.buttonFace
    }
}
