import QtQuick

// Scroll bar bound to a Flickable. The thumb is a fixed-size square, as in
// Windows 3.1, rather than proportional to the visible share.
Item {
    id: bar

    property Flickable flickable: null
    property bool vertical: true
    property int step: 16

    readonly property int thickness: Theme.scrollBarSize
    readonly property real contentSize: !flickable ? 0 : vertical ? flickable.contentHeight : flickable.contentWidth
    readonly property real viewSize: !flickable ? 0 : vertical ? flickable.height : flickable.width
    readonly property real maxOffset: Math.max(0, contentSize - viewSize)
    readonly property real offset: !flickable ? 0 : vertical ? flickable.contentY : flickable.contentX
    readonly property bool scrollable: maxOffset > 0
    readonly property int length: vertical ? height : width
    // The thumb overlaps the arrow buttons' inner edges by one pixel.
    readonly property int travel: Math.max(0, length - 3 * thickness + 2)
    readonly property int thumbPosition: thickness - 1 + (maxOffset > 0 ? Math.round(travel * offset / maxOffset) : 0)

    function scrollTo(value) {
        if (!flickable)
            return
        var clamped = Math.max(0, Math.min(maxOffset, Math.round(value)))
        if (vertical)
            flickable.contentY = clamped
        else
            flickable.contentX = clamped
    }
    function scrollBy(delta) { scrollTo(offset + delta) }

    implicitWidth: thickness
    implicitHeight: thickness

    Rectangle {
        anchors.fill: parent
        color: Theme.scrollbar
        border.color: Theme.windowFrame
        border.width: 1
    }

    MouseArea {
        anchors.fill: parent
        enabled: bar.scrollable
        onPressed: (mouse) => {
            var position = bar.vertical ? mouse.y : mouse.x
            bar.scrollBy(position < bar.thumbPosition ? -bar.viewSize : bar.viewSize)
        }
    }

    ScrollArrow {
        direction: bar.vertical ? "up" : "left"
        enabled: bar.scrollable
        onStepped: bar.scrollBy(-bar.step)
    }
    ScrollArrow {
        x: bar.vertical ? 0 : bar.width - width
        y: bar.vertical ? bar.height - height : 0
        direction: bar.vertical ? "down" : "right"
        enabled: bar.scrollable
        onStepped: bar.scrollBy(bar.step)
    }

    Item {
        id: thumb
        visible: bar.scrollable && bar.travel > 0
        x: bar.vertical ? 0 : bar.thumbPosition
        y: bar.vertical ? bar.thumbPosition : 0
        width: bar.thickness
        height: bar.thickness

        Rectangle { anchors.fill: parent; color: Theme.windowFrame }
        Bevel { x: 1; y: 1; width: parent.width - 2; height: parent.height - 2 }

        MouseArea {
            anchors.fill: parent
            property real grabOffset: 0
            onPressed: (mouse) => { grabOffset = bar.vertical ? mouse.y : mouse.x }
            onPositionChanged: (mouse) => {
                if (!pressed || bar.travel <= 0)
                    return
                var point = mapToItem(bar, mouse.x, mouse.y)
                var along = (bar.vertical ? point.y : point.x) - grabOffset - (bar.thickness - 1)
                bar.scrollTo(bar.maxOffset * along / bar.travel)
            }
        }
    }
}
