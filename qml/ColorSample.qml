import QtQuick
import Win31DE

// The picture in the Color dialog: an inactive window behind an active one,
// drawn in the colours being chosen rather than the ones in use. With the
// palette open, clicking a part of it names that part as the screen element
// to colour.
Item {
    id: sample

    property var colors: []           // twenty-one colours, in screen element order
    property bool selecting: false
    property int buttonTurn: 0        // clicks on the button go round its four colours
    property bool highlightTurn: false
    signal elementPicked(int element)
    signal released()

    readonly property int ch: Theme.systemCharHeight
    readonly property int capHeight: ch + 2
    readonly property int lineHeight: ch + 1
    readonly property var g: layout(width, height)

    function c(index) { return index < colors.length ? colors[index] : "#000000" }
    function box(l, t, r, b) { return { l: l, t: t, r: r, b: b } }
    function inside(rect, px, py) { return px >= rect.l && px < rect.r && py >= rect.t && py < rect.b }

    // Every rectangle of the picture, from the size of the area. The sums
    // are the original's, with the caption button taken as 18 pixels wide and
    // the scroll bar as 17.
    function layout(w, h) {
        var cap = capHeight, size = 18, bar = 17
        var o2t = cap >> 1, i2t = o2t + 6, cap2t = i2t + 1, cap2b = cap2t + cap
        var ot = cap2b, it = ot + 6, capt = it + 1, capb = capt + cap
        var mbt = capb + 1, mbb = mbt + cap, mdit = mbb + 1
        var mb2t = cap2b + 1, mb2b = mb2t + cap, mdi2t = mb2b + 1
        var ob = h - 8 + 1, ib = ob - 6, mdib = ib - 1
        var o2b = ob - (cap >> 1), i2b = o2b - 6, mdi2b = i2b - 1
        var o2l = size >> 1, i2l = o2l + 5, cap2l = i2l + 1
        var ol = i2l + (size >> 2), il = ol + 5, capl = il + 1
        var or = w - (size >> 1), ir = or - 6, capr = ir - 1
        var sfl = ir - bar, mdir = sfl
        var o2r = or - (size >> 1), i2r = o2r - 6, cap2r = i2r - 1

        var mdi = box(capl, mdit, mdir, mdib)
        var frame = box(mdi.l + ((mdi.r - mdi.l) >> 1), mdi.t, mdi.r, mdi.b)
        var dx = (frame.r - frame.l) >> 4, dy = (frame.b - frame.t) >> 4
        frame = box(frame.l + dx, frame.t + dy, frame.r - dx, frame.b - dy)
        var client = box(frame.l + 1, frame.t + 1, frame.r - 1, frame.b - 1)
        var half = box(client.l, client.t + ((client.b - client.t) >> 1), client.r, client.b)
        var bx = Math.ceil((half.r - half.l) / 8), by = Math.ceil((half.b - half.t) / 8)
        var pullRight = mdi.r - ((mdi.r - mdi.l) >> 1)
        pullRight -= (pullRight - (mdi.l - 1)) >> 4
        var pull = box(mdi.l - 1, mdi.t - 1, pullRight, mdi.t - 1 + 2 * lineHeight)
        return {
            outer2: box(o2l, o2t, o2r, o2b), inner2: box(i2l, i2t, i2r, i2b),
            cap2: box(cap2l, cap2t, cap2r, cap2b), menu2: box(cap2l, mb2t, cap2r, mb2b),
            mdi2: box(cap2l, mdi2t, cap2r, mdi2b),
            outer: box(ol, ot, or, ob), inner: box(il, it, ir, ib),
            cap: box(capl, capt, capr, capb), menu: box(capl, mbt, capr, mbb), mdi: mdi,
            scrollFrame: box(sfl, mbb, ir, ib), up: box(sfl, mbb, ir, mbb + bar),
            down: box(sfl, ib - bar, ir, ib), trough: box(sfl, mbb + bar - 1, ir, ib - bar + 1),
            frame: frame, client: client,
            button: box(half.l + bx, half.t + by, half.r - bx, half.b - by),
            pull: pull,
            gray: box(pull.l + 1, pull.t + 1, pull.r, pull.b - lineHeight),
            high: box(pull.l + 1, pull.t + lineHeight, pull.r - 1, pull.b - 1),
            tickLeft: il + size, tickRight: ir - 1 - size - 1,
            tickTop: capb, tickBottom: mdib - cap - 1, tickTop2: cap2b, tickBottom2: mdi2b - cap - 1
        }
    }

    // The screen element under a point, by its place in the element list.
    function elementAt(px, py) {
        if (inside(g.mdi, px, py) || (inside(g.mdi2, px, py) && !inside(g.outer, px, py))) {
            if (inside(g.client, px, py)) {
                var text = Qt.rect(windowText.x + (windowText.width - windowText.contentWidth) / 2,
                                   windowText.y, windowText.contentWidth, windowText.contentHeight)
                if (px >= text.x && px < text.x + text.width && py >= text.y && py < text.y + text.height)
                    return 3
                if (inside(g.button, px, py)) {
                    var turn = [13, 14, 15, 20][buttonTurn % 4]
                    buttonTurn++
                    return turn
                }
                return 2
            }
            if (inside(g.pull, px, py)) {
                if (inside(g.gray, px, py))
                    return 16
                highlightTurn = !highlightTurn
                return highlightTurn ? 17 : 18
            }
            return 1
        }
        if (inside(g.outer, px, py)) {
            if (inside(g.menu, px, py))
                return px < g.menu.l + 4 + menuText.contentWidth ? 5 : 4
            if (inside(g.cap, px, py))
                return px >= title.x - 2 && px < title.x + title.contentWidth + 2 ? 8 : 6
            if (inside(g.up, px, py) || inside(g.down, px, py))
                return -1
            if (inside(g.trough, px, py))
                return 12
            if (!inside(g.inner, px, py))
                return px > g.outer.l && px < g.outer.r - 1 && py > g.outer.t && py < g.outer.b - 1 ? 9 : 11
            return 11
        }
        if (inside(g.outer2, px, py)) {
            if (inside(g.menu2, px, py))
                return 4
            if (inside(g.cap2, px, py))
                return px >= title2.x - 2 && px < title2.x + title2.contentWidth + 2 ? 19 : 7
            if (!inside(g.inner2, px, py))
                return px > g.outer2.l && px < g.outer2.r - 1 && py > g.outer2.t && py < g.outer2.b - 1 ? 10 : 11
            return 11
        }
        return 0
    }

    clip: true

    component Box: Rectangle {
        property var at: ({ l: 0, t: 0, r: 0, b: 0 })
        x: at.l
        y: at.t
        width: Math.max(0, at.r - at.l)
        height: Math.max(0, at.b - at.t)
    }
    component Words: Text {
        font: Theme.systemFont
        renderType: Text.NativeRendering
        textFormat: Text.PlainText
    }

    Rectangle { anchors.fill: parent; color: sample.c(0) }

    // The inactive window.
    Box { at: sample.g.outer2; color: sample.c(10); border.color: sample.c(11); border.width: 1 }
    Rectangle { x: sample.g.outer2.l; y: sample.g.tickTop2; width: 6; height: 1; color: sample.c(11) }
    Rectangle { x: sample.g.outer2.l; y: sample.g.tickBottom2; width: 6; height: 1; color: sample.c(11) }
    Box { at: sample.g.inner2; color: sample.c(11) }
    Box { at: sample.g.cap2; color: sample.c(7) }
    Words {
        id: title2
        x: ((sample.g.cap2.l + sample.g.cap2.r) >> 1) - (Math.ceil(contentWidth) >> 1)
        y: sample.g.cap2.t
        text: "Inactive"
        color: sample.c(19)
    }
    Box { at: sample.g.menu2; color: sample.c(4) }
    Box { at: sample.g.mdi2; color: sample.c(1) }

    // The active window.
    Box { at: sample.g.outer; color: sample.c(9); border.color: sample.c(11); border.width: 1 }
    Repeater {
        model: [sample.g.tickLeft, sample.g.tickRight]
        Item {
            required property int modelData
            Rectangle { x: modelData; y: sample.g.outer.t; width: 1; height: 7; color: sample.c(11) }
            Rectangle { x: modelData; y: sample.g.outer.b - 7; width: 1; height: 7; color: sample.c(11) }
        }
    }
    Repeater {
        model: [sample.g.tickTop, sample.g.tickBottom]
        Item {
            required property int modelData
            Rectangle { x: sample.g.outer.l; y: modelData; width: 6; height: 1; color: sample.c(11) }
            Rectangle { x: sample.g.outer.r - 7; y: modelData; width: 7; height: 1; color: sample.c(11) }
        }
    }
    Box { at: sample.g.inner; color: sample.c(11) }
    Box { at: sample.g.cap; color: sample.c(6) }
    Words {
        id: title
        x: ((sample.g.cap.l + sample.g.cap.r) >> 1) - (Math.ceil(contentWidth) >> 1)
        y: sample.g.cap.t
        text: "Active"
        color: sample.c(8)
    }
    Box { at: sample.g.menu; color: sample.c(4) }
    Words {
        id: menuText
        x: sample.g.menu.l + 4
        y: sample.g.menu.t
        text: "File  Edit"
        color: sample.c(5)
    }
    Box { at: sample.g.mdi; color: sample.c(1) }

    // Its scroll bar, which has no thumb.
    Box { at: sample.g.scrollFrame; color: sample.c(11) }
    Box { at: sample.g.trough; color: sample.c(12); border.color: sample.c(11); border.width: 1 }
    ScrollArrow { x: sample.g.up.l; y: sample.g.up.t; direction: "up"; enabled: true }
    ScrollArrow { x: sample.g.down.l; y: sample.g.down.t; direction: "down"; enabled: true }

    // The document in its workspace, with a push button.
    Box { at: sample.g.frame; color: sample.c(11) }
    Box { at: sample.g.client; color: sample.c(2) }
    Words {
        id: windowText
        x: sample.g.client.l
        y: sample.g.client.t
        width: sample.g.client.r - sample.g.client.l
        text: "Window Text"
        color: sample.c(3)
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
    }
    Item {
        id: button
        x: sample.g.button.l
        y: sample.g.button.t
        width: sample.g.button.r - sample.g.button.l
        height: sample.g.button.b - sample.g.button.t

        Rectangle { x: 1; width: parent.width - 2; height: 1; color: sample.c(11) }
        Rectangle { x: 1; y: parent.height - 1; width: parent.width - 2; height: 1; color: sample.c(11) }
        Rectangle { y: 1; width: 1; height: parent.height - 2; color: sample.c(11) }
        Rectangle { x: parent.width - 1; y: 1; width: 1; height: parent.height - 2; color: sample.c(11) }
        Rectangle { x: 1; y: 1; width: parent.width - 2; height: parent.height - 2; color: sample.c(14) }
        Rectangle { x: 1; y: 1; width: parent.width - 3; height: parent.height - 3; color: sample.c(20) }
        Rectangle { x: 2; y: 2; width: parent.width - 4; height: parent.height - 4; color: sample.c(14) }
        Rectangle { x: 2; y: 2; width: parent.width - 5; height: parent.height - 5; color: sample.c(20) }
        Rectangle { x: 3; y: 3; width: parent.width - 6; height: parent.height - 6; color: sample.c(13) }
        Words {
            anchors.centerIn: parent
            text: "OK"
            color: sample.c(15)
        }
    }

    // The menu hanging from the menu bar.
    Box { at: sample.g.pull; color: sample.c(4); border.color: sample.c(11); border.width: 1 }
    Words { x: sample.g.gray.l; y: sample.g.gray.t; text: "Disabled"; color: sample.c(16) }
    Box {
        at: sample.g.high
        color: sample.c(17)
        clip: true
        Words { text: "Highlighted"; color: sample.c(18) }
    }

    MouseArea {
        anchors.fill: parent
        enabled: sample.selecting
        onPressed: (mouse) => sample.elementPicked(sample.elementAt(mouse.x, mouse.y))
        onPositionChanged: (mouse) => {
            if (pressed && containsMouse)
                sample.elementPicked(sample.elementAt(mouse.x, mouse.y))
        }
        onReleased: sample.released()
    }
}
