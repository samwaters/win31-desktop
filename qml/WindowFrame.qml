import QtQuick
import Win31DE

// Windows 3.1 window chrome: frame, caption bar, system-menu box and the
// minimize / maximize buttons. Children are placed in the client area.
//
// Geometry follows the original non-client layout. `lineOffset` is where the
// inner black frame line sits: after the three-pixel sizing border, after the
// four-pixel dialog band, or at the very edge for a plain bordered window.
Item {
    id: frame

    property string title: ""
    property bool active: true
    property string frameStyle: "sizable"   // "sizable", "border" or "dialog"
    // Off for a program that draws its own title bar: the frame is then just
    // the border, so the window does not carry two title bars.
    property bool showCaption: true
    property bool sysMenu: true
    property bool mdiChild: false
    property bool minBox: false
    property bool maxBox: false
    property bool maximized: false
    property bool movable: true
    property bool resizable: frameStyle === "sizable"
    // When set, the sizing border only reports the geometry the user is
    // dragging towards (resizeDragged) and the owner applies it.
    property bool customResize: false
    property Item moveTarget: frame
    // Top-level windows keep to the sizing grid set in Control Panel.
    property bool snapToGrid: false
    function gridded(value) { return snapToGrid ? Config.snap(value) : value }
    property int minimumWidth: 2 * (leftInset + Theme.captionButton + 1) + 40
    property int minimumHeight: topInset + bottomInset
    property color clientColor: Theme.window

    default property alias content: client.data
    readonly property alias clientItem: client
    property alias clipContent: client.clip

    readonly property bool isDialog: frameStyle === "dialog"
    readonly property bool isSizable: frameStyle === "sizable"
    readonly property int lineOffset: isSizable ? Theme.sizeBorder : isDialog ? Theme.dialogFrame : 0
    readonly property int leftInset: lineOffset + 1
    readonly property int rightInset: lineOffset + 1
    readonly property int topInset: lineOffset + (showCaption ? Theme.captionHeight : 1)
    readonly property int bottomInset: lineOffset + 1

    // Caption row: 18 pixels of content between the frame line and the
    // line that closes the caption off from the client area.
    readonly property int capLeft: lineOffset + 1 + (isDialog ? 1 : 0)
    readonly property int capRight: width - capLeft
    readonly property int capTop: lineOffset + 1
    readonly property int buttonCount: (minBox ? 1 : 0) + (maxBox ? 1 : 0)
    readonly property int titleLeft: capLeft + (sysMenu ? Theme.captionButton + 1 : 0)
    readonly property int titleRight: capRight - buttonCount * (Theme.captionButton + 1)
    // Where the system menu drops from.
    readonly property int menuTop: showCaption ? capTop + Theme.captionButton + 1 : topInset

    // The whole window counts as under the pointer, so that what lies behind
    // it does not: without this an application would go on reacting to the
    // mouse, and changing the pointer's shape, through a window in front of
    // it. Clicks and the wheel stop here for the same reason: a click on an
    // empty part of the window must not reach the window or desktop behind.
    // It is the first child, so everything else in the window comes before it.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: (wheel) => { wheel.accepted = true }
    }

    signal activated()
    signal minimizeRequested()
    signal maximizeRequested()
    signal closeRequested()
    signal systemMenuRequested()
    signal moveFinished()
    signal resizeStarted(int edges)
    signal resizeDragged(int edges, rect geometry)
    signal resizeFinished()

    // Outer line, plus the border band between it and the inner line.
    Rectangle {
        anchors.fill: parent
        color: frame.isDialog ? (frame.active ? Theme.activeCaption : Theme.inactiveCaption)
                              : (frame.active ? Theme.activeBorder : Theme.inactiveBorder)
        border.color: Theme.windowFrame
        border.width: Theme.border
    }

    // Inner frame line (sizable) or the window-coloured inset a dialog shows
    // between its band and its caption.
    Rectangle {
        visible: frame.lineOffset > 0
        x: frame.lineOffset + (frame.isDialog ? 1 : 0)
        y: frame.lineOffset
        width: frame.width - 2 * x
        height: frame.height - y - frame.lineOffset - (frame.isDialog ? 1 : 0)
        color: Theme.window
        border.color: Theme.windowFrame
        border.width: frame.isDialog ? 0 : Theme.border
    }

    // Notches marking off the diagonal drag areas of the sizing border.
    Item {
        id: notches
        anchors.fill: parent
        visible: frame.isSizable
        readonly property int inset: Theme.captionButton + frame.lineOffset + 1
        readonly property int depth: frame.lineOffset - 1

        Rectangle { x: notches.inset; y: 1; width: 1; height: notches.depth; color: Theme.windowFrame }
        Rectangle { x: frame.width - notches.inset - 1; y: 1; width: 1; height: notches.depth; color: Theme.windowFrame }
        Rectangle { x: notches.inset; y: frame.height - frame.lineOffset; width: 1; height: notches.depth; color: Theme.windowFrame }
        Rectangle { x: frame.width - notches.inset - 1; y: frame.height - frame.lineOffset; width: 1; height: notches.depth; color: Theme.windowFrame }
        Rectangle { x: 1; y: notches.inset; width: notches.depth; height: 1; color: Theme.windowFrame }
        Rectangle { x: 1; y: frame.height - notches.inset - 1; width: notches.depth; height: 1; color: Theme.windowFrame }
        Rectangle { x: frame.width - frame.lineOffset; y: notches.inset; width: notches.depth; height: 1; color: Theme.windowFrame }
        Rectangle { x: frame.width - frame.lineOffset; y: frame.height - notches.inset - 1; width: notches.depth; height: 1; color: Theme.windowFrame }
    }

    // Line between the caption and the client area.
    Rectangle {
        visible: frame.showCaption
        x: frame.capLeft
        y: frame.capTop + Theme.captionButton
        width: frame.capRight - frame.capLeft
        height: 1
        color: Theme.windowFrame
    }

    // System-menu box.
    Rectangle {
        id: systemBox
        visible: frame.sysMenu && frame.showCaption
        x: frame.capLeft
        y: frame.capTop
        width: Theme.captionButton
        height: Theme.captionButton
        color: Theme.buttonFace

        PixelGlyph {
            rows: frame.mdiChild ? Glyphs.systemMenuChild : Glyphs.systemMenu
            colors: ({ "#": Theme.windowFrame, "W": Theme.buttonHighlight, "s": Theme.buttonShadow })
            x: frame.mdiChild ? 6 : 2
            y: 7
            width: implicitWidth
            height: implicitHeight
        }

        MouseArea {
            anchors.fill: parent
            onClicked: frame.systemMenuRequested()
            onDoubleClicked: frame.closeRequested()
        }
    }
    Rectangle {
        visible: frame.sysMenu && frame.showCaption
        x: frame.capLeft + Theme.captionButton
        y: frame.capTop
        width: 1
        height: Theme.captionButton + 1
        color: Theme.windowFrame
    }

    // Title bar.
    Rectangle {
        id: titleBar
        visible: frame.showCaption
        x: frame.titleLeft
        y: frame.capTop
        width: Math.max(0, frame.titleRight - frame.titleLeft)
        height: Theme.captionButton
        color: frame.active ? Theme.activeCaption : Theme.inactiveCaption
        clip: true

        Text {
            x: Math.max(0, Math.floor((titleBar.width - width) / 2))
            y: Math.floor((titleBar.height - height) / 2)
            text: frame.title
            font: Theme.systemFont
            color: frame.active ? Theme.captionText : Theme.inactiveCaptionText
            renderType: Text.NativeRendering
            textFormat: Text.PlainText
        }

        MouseArea {
            id: mover
            anchors.fill: parent
            property point origin
            property point startPosition

            onPressed: (mouse) => {
                origin = mapToItem(frame.moveTarget.parent, mouse.x, mouse.y)
                startPosition = Qt.point(frame.moveTarget.x, frame.moveTarget.y)
            }
            onPositionChanged: (mouse) => {
                if (!pressed || !frame.movable || frame.maximized)
                    return
                var point = mapToItem(frame.moveTarget.parent, mouse.x, mouse.y)
                frame.moveTarget.x = frame.gridded(Math.round(startPosition.x + point.x - origin.x))
                frame.moveTarget.y = frame.gridded(Math.round(startPosition.y + point.y - origin.y))
            }
            onReleased: frame.moveFinished()
            onDoubleClicked: {
                if (frame.maxBox)
                    frame.maximizeRequested()
            }
        }
    }

    Row {
        visible: frame.showCaption
        x: frame.titleRight
        y: frame.capTop
        CaptionButton {
            visible: frame.minBox
            kind: "minimize"
            onClicked: frame.minimizeRequested()
        }
        CaptionButton {
            visible: frame.maxBox
            kind: frame.maximized ? "restore" : "maximize"
            onClicked: frame.maximizeRequested()
        }
    }

    Item {
        id: client
        x: frame.leftInset
        y: frame.topInset
        width: Math.max(0, frame.width - frame.leftInset - frame.rightInset)
        height: Math.max(0, frame.height - frame.topInset - frame.bottomInset)
        clip: true

        Rectangle { anchors.fill: parent; color: frame.clientColor }
    }

    // Sizing border: three strips per side, the outer two acting as corners.
    Repeater {
        model: 12

        MouseArea {
            id: handle
            required property int index

            readonly property int side: Math.floor(index / 3)   // 0 top, 1 bottom, 2 left, 3 right
            readonly property int part: index % 3                // 0 start, 1 middle, 2 end
            readonly property int grip: frame.lineOffset + 1
            readonly property int corner: Theme.captionButton + frame.lineOffset + 2
            readonly property bool horizontal: side < 2
            readonly property int edges: {
                var lead = part === 0, trail = part === 2
                if (side === 0) return 4 | (lead ? 1 : 0) | (trail ? 2 : 0)
                if (side === 1) return 8 | (lead ? 1 : 0) | (trail ? 2 : 0)
                if (side === 2) return 1 | (lead ? 4 : 0) | (trail ? 8 : 0)
                return 2 | (lead ? 4 : 0) | (trail ? 8 : 0)
            }

            property point origin
            property rect startGeometry

            enabled: frame.resizable && !frame.maximized
            visible: enabled
            x: horizontal ? (part === 0 ? 0 : part === 1 ? corner : frame.width - corner)
                          : (side === 2 ? 0 : frame.width - grip)
            y: horizontal ? (side === 0 ? 0 : frame.height - grip)
                          : (part === 0 ? grip : part === 1 ? corner : frame.height - corner)
            width: horizontal ? (part === 1 ? Math.max(0, frame.width - 2 * corner) : corner) : grip
            height: horizontal ? grip
                               : (part === 1 ? Math.max(0, frame.height - 2 * corner) : corner - grip)
            cursorShape: (edges === 5 || edges === 10) ? Qt.SizeFDiagCursor
                       : (edges === 6 || edges === 9) ? Qt.SizeBDiagCursor
                       : (edges & 3) ? Qt.SizeHorCursor : Qt.SizeVerCursor

            onPressed: (mouse) => {
                var target = frame.moveTarget
                origin = mapToItem(target.parent, mouse.x, mouse.y)
                startGeometry = Qt.rect(target.x, target.y, target.width, target.height)
                frame.resizeStarted(edges)
            }
            onPositionChanged: (mouse) => {
                if (!pressed)
                    return
                var target = frame.moveTarget
                var point = mapToItem(target.parent, mouse.x, mouse.y)
                var dx = Math.round(point.x - origin.x)
                var dy = Math.round(point.y - origin.y)
                var left = startGeometry.x, top = startGeometry.y
                var newWidth = startGeometry.width, newHeight = startGeometry.height
                if (edges & 2)
                    newWidth = Math.max(frame.minimumWidth, startGeometry.width + dx)
                if (edges & 8)
                    newHeight = Math.max(frame.minimumHeight, startGeometry.height + dy)
                if (edges & 1) {
                    newWidth = Math.max(frame.minimumWidth, startGeometry.width - dx)
                    left = startGeometry.x + startGeometry.width - newWidth
                }
                if (edges & 4) {
                    newHeight = Math.max(frame.minimumHeight, startGeometry.height - dy)
                    top = startGeometry.y + startGeometry.height - newHeight
                }
                if (frame.snapToGrid && Config.gridGranularity > 0) {
                    var right = frame.gridded(left + newWidth), bottom = frame.gridded(top + newHeight)
                    left = frame.gridded(left)
                    top = frame.gridded(top)
                    newWidth = Math.max(frame.minimumWidth, right - left)
                    newHeight = Math.max(frame.minimumHeight, bottom - top)
                }
                if (frame.customResize) {
                    frame.resizeDragged(edges, Qt.rect(left, top, newWidth, newHeight))
                } else {
                    target.x = left
                    target.y = top
                    target.width = newWidth
                    target.height = newHeight
                }
            }
            onReleased: frame.resizeFinished()
        }
    }

    // Any press inside the window activates it, then carries on to whatever
    // was under the pointer. A mouse area normally brings an arrow pointer
    // with it, which would hide the shapes of the items beneath; resetting
    // the shape removes it.
    MouseArea {
        anchors.fill: parent
        z: 1000
        acceptedButtons: Qt.AllButtons
        cursorShape: undefined
        onPressed: (mouse) => {
            frame.activated()
            mouse.accepted = false
        }
    }
}
