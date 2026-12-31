import QtQuick
import Win31DE

// A horizontal scroll bar used as a control in its own right: it holds a
// position between `minimum` and `maximum`. The owner changes `value` in
// answer to `scrolled`, as a dialog does with scroll-bar messages.
FocusScope {
    id: bar

    property int minimum: 0
    property int maximum: 100
    property int value: 0
    property string mnemonic: ""
    // "lineLeft", "lineRight", "pageLeft", "pageRight", "top", "bottom", or
    // "thumb" with the position the thumb was dropped at.
    signal scrolled(string action, int position)
    signal released()

    readonly property int arrowWidth: Math.min(Theme.scrollBarSize, Math.floor(width / 3))
    readonly property int thumbWidth: arrowWidth
    readonly property int travel: Math.max(0, width - 2 * arrowWidth - thumbWidth + 2)
    readonly property int span: Math.max(1, maximum - minimum)
    readonly property int shown: thumbArea.pressed ? thumbArea.dragValue : value
    readonly property int thumbPosition: arrowWidth - 1 + Math.round(travel * (Math.max(minimum, Math.min(maximum, shown)) - minimum) / span)
    property bool caretOn: true

    implicitWidth: 100
    implicitHeight: Theme.scrollBarSize

    Rectangle {
        anchors.fill: parent
        color: Theme.scrollbar
        border.color: Theme.windowFrame
        border.width: 1
    }

    MouseArea {
        anchors.fill: parent
        onPressed: (mouse) => {
            bar.forceActiveFocus()
            page.direction = mouse.x < bar.thumbPosition ? -1 : 1
            page.fire()
            page.interval = 300
            page.start()
        }
        onReleased: { page.stop(); bar.released() }
        onCanceled: page.stop()
    }
    Timer {
        id: page
        property int direction: 1
        repeat: true
        function fire() { bar.scrolled(direction < 0 ? "pageLeft" : "pageRight", bar.value) }
        onTriggered: { interval = 50; fire() }
    }

    Repeater {
        model: 2

        Item {
            id: arrow
            required property int index
            readonly property bool down: arrowArea.pressed && arrowArea.containsMouse

            x: index === 0 ? 0 : bar.width - width
            width: bar.arrowWidth
            height: bar.height

            Rectangle { anchors.fill: parent; color: Theme.windowFrame }
            Bevel { x: 1; y: 1; width: parent.width - 2; height: parent.height - 2; pressed: arrow.down }
            PixelGlyph {
                rows: arrow.index === 0 ? Glyphs.scrollLeft : Glyphs.scrollRight
                colors: ({ "#": bar.enabled ? Theme.buttonText : Theme.buttonShadow })
                x: Math.floor((arrow.width - 7) / 2) + (arrow.down ? 1 : 0)
                y: Math.floor((arrow.height - 7) / 2) + (arrow.down ? 1 : 0)
                width: implicitWidth
                height: implicitHeight
            }
            MouseArea {
                id: arrowArea
                anchors.fill: parent
                function fire() { bar.scrolled(arrow.index === 0 ? "lineLeft" : "lineRight", bar.value) }
                function begin() {
                    bar.forceActiveFocus()
                    fire()
                    line.interval = 300
                    line.start()
                }
                onPressed: begin()
                onDoubleClicked: begin()
                onReleased: { line.stop(); bar.released() }
                onCanceled: line.stop()
            }
            Timer {
                id: line
                repeat: true
                onTriggered: {
                    interval = 50
                    if (arrow.down)
                        arrowArea.fire()
                }
            }
        }
    }

    Item {
        id: thumb
        x: bar.thumbPosition
        width: bar.thumbWidth
        height: bar.height

        Rectangle { anchors.fill: parent; color: Theme.windowFrame }
        Bevel { x: 1; y: 1; width: parent.width - 2; height: parent.height - 2 }
        // The focus shows as a flashing grey block on the thumb.
        Rectangle {
            visible: bar.activeFocus && bar.caretOn
            x: 4; y: 4
            width: parent.width - 8
            height: parent.height - 8
            color: Theme.buttonShadow
        }

        MouseArea {
            id: thumbArea
            anchors.fill: parent
            property real grab: 0
            property int dragValue: 0
            onPressed: (mouse) => {
                bar.forceActiveFocus()
                grab = mouse.x
                dragValue = bar.value
            }
            onPositionChanged: (mouse) => {
                if (!pressed || bar.travel <= 0)
                    return
                var along = mapToItem(bar, mouse.x, mouse.y).x - grab - (bar.arrowWidth - 1)
                dragValue = Math.max(bar.minimum, Math.min(bar.maximum,
                                     bar.minimum + Math.round(bar.span * along / bar.travel)))
            }
            onReleased: {
                bar.scrolled("thumb", dragValue)
                bar.released()
            }
        }
    }

    Timer {
        interval: Math.max(100, Config.cursorBlinkRate)
        repeat: true
        running: bar.activeFocus
        onRunningChanged: bar.caretOn = true
        onTriggered: bar.caretOn = !bar.caretOn
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) scrolled("lineLeft", value)
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) scrolled("lineRight", value)
        else if (event.key === Qt.Key_PageUp) scrolled("pageLeft", value)
        else if (event.key === Qt.Key_PageDown) scrolled("pageRight", value)
        else if (event.key === Qt.Key_Home) scrolled("top", value)
        else if (event.key === Qt.Key_End) scrolled("bottom", value)
        else return
        released()
        event.accepted = true
    }
}
