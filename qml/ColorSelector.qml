import QtQuick
import Win31DE

// Custom Color Selector: a colour chosen by hue and saturation on the large
// square and by luminosity on the bar beside it, or typed as numbers. It
// stays open beside the Color dialog; Add Color puts the colour in one of
// that dialog's custom boxes.
DialogWindow {
    id: selector

    property int hue: 160
    property int sat: 0
    property int lum: 0
    property int red: 0
    property int green: 0
    property int blue: 0
    readonly property color current: Qt.rgba(red / 255, green / 255, blue / 255, 1)
    readonly property var fields: [hueField, satField, lumField, redField, greenField, blueField]
    readonly property var tops: [239, 240, 240, 255, 255, 255]
    signal addColor(color value)

    function show(value) {
        loadColor(value)
        open()
    }
    function loadColor(value) {
        setRgb(Math.round(value.r * 255), Math.round(value.g * 255), Math.round(value.b * 255))
    }
    function values() { return [hue, sat, lum, red, green, blue] }
    function refill(except) {
        var now = values()
        for (var i = 0; i < fields.length; ++i) {
            if (fields[i] !== except)
                fields[i].text = String(now[i])
        }
    }
    function setRgb(r, g, b, except) {
        red = r; green = g; blue = b
        var hi = Math.max(r, g, b), lo = Math.min(r, g, b)
        var sum = hi + lo, dif = hi - lo
        lum = Math.floor((sum * 240 + 255) / 510)
        if (dif === 0) {
            sat = 0
            hue = 160
        } else {
            sat = lum <= 120 ? Math.floor((dif * 240 + Math.floor(sum / 2)) / sum)
                             : Math.floor((dif * 240 + Math.floor((510 - sum) / 2)) / (510 - sum))
            var rd = Math.floor(((hi - r) * 40 + Math.floor(dif / 2)) / dif)
            var gd = Math.floor(((hi - g) * 40 + Math.floor(dif / 2)) / dif)
            var bd = Math.floor(((hi - b) * 40 + Math.floor(dif / 2)) / dif)
            var h = r === hi ? bd - gd : g === hi ? 80 + rd - bd : 160 + gd - rd
            if (h < 0) h += 240
            if (h > 240) h -= 240
            hue = h
        }
        refill(except)
    }
    function part(n1, n2, h) {
        if (h > 240) h -= 240
        if (h < 0) h += 240
        if (h < 40) return n1 + Math.floor(((n2 - n1) * h + 20) / 40)
        if (h < 120) return n2
        if (h < 160) return n1 + Math.floor(((n2 - n1) * (160 - h) + 20) / 40)
        return n1
    }
    function rgbOf(h, l, s) {
        if (s === 0) {
            var grey = Math.floor(l * 255 / 240)
            return [grey, grey, grey]
        }
        var m2 = l <= 120 ? Math.floor((l * (240 + s) + 120) / 240) : l + s - Math.floor((l * s + 120) / 240)
        var m1 = 2 * l - m2
        return [Math.min(255, Math.floor((part(m1, m2, h + 80) * 255 + 120) / 240)),
                Math.min(255, Math.floor((part(m1, m2, h) * 255 + 120) / 240)),
                Math.min(255, Math.floor((part(m1, m2, h - 80) * 255 + 120) / 240))]
    }
    function hex(parts) {
        function two(v) { return (v < 16 ? "0" : "") + v.toString(16) }
        return "#" + two(parts[0]) + two(parts[1]) + two(parts[2])
    }
    function setHls(h, s, l, except) {
        hue = h; sat = s; lum = l
        var parts = rgbOf(h, l, s)
        red = parts[0]; green = parts[1]; blue = parts[2]
        refill(except)
    }
    function setPart(index, value, except) {
        var now = values()
        now[index] = value
        if (index < 3)
            setHls(now[0], now[1], now[2], except)
        else
            setRgb(now[3], now[4], now[5], except)
    }
    // A number typed into one of the six fields.
    function typed(index) {
        var field = fields[index]
        if (field.text === "")
            return
        if (!/^\d+$/.test(field.text)) {
            field.text = String(values()[index])
            field.selectAll()
            return
        }
        var value = parseInt(field.text, 10)
        if (value > tops[index]) {
            value = tops[index]
            setPart(index, value)
        } else if (value !== values()[index]) {
            setPart(index, value, field)
        }
    }
    // The arrows beside a field: one step, or a large one with the right
    // button; with Shift, to the end of the range or its middle. Hue goes
    // round; the others stop at their ends.
    function step(index, arrow, direction, page) {
        var top = tops[index], value = values()[index]
        if (arrow.shiftHeld) {
            value = page ? (index < 3 ? 120 : 128) : direction > 0 ? (index === 0 ? 0 : top) : (index === 0 ? top : 0)
        } else {
            value += direction * (page ? (index < 3 ? 40 : 32) : 1)
            if (index === 0)
                value = value > top ? 0 : value < 0 ? top : value
            else
                value = Math.max(0, Math.min(top, value))
        }
        setPart(index, value)
        fields[index].forceActiveFocus()
    }

    title: "Custom Color Selector"
    modeless: true
    clientWidth: Theme.dluX(150)
    clientHeight: Theme.dluY(190)
    focusChain: [hueField, satField, lumField, redField, greenField, blueField, addButton, closeButton, helpButton]
    initialFocus: hueField
    onAccepted: close()
    onRejected: close()

    // Hue across, saturation down, at middling luminosity.
    Rectangle {
        id: rainbowFrame
        x: Theme.dluX(4); y: Theme.dluY(4); width: Theme.dluX(114); height: Theme.dluY(112)
        color: "#000000"

        Canvas {
            id: rainbow
            x: 1; y: 1
            width: parent.width - 2
            height: parent.height - 2
            onPaint: {
                var context = getContext("2d")
                for (var k = 0; k < 60; ++k) {
                    var left = Math.floor(4 * k * width / 240)
                    var right = Math.floor((4 * k + 4) * width / 240)
                    for (var j = 0; j < 30; ++j) {
                        var top = Math.floor(j * height / 30)
                        var bottom = Math.floor((j + 1) * height / 30)
                        context.fillStyle = selector.hex(selector.rgbOf(4 * k, 120, 240 - 8 * j))
                        context.fillRect(left, top, right - left, bottom - top)
                    }
                }
            }
        }
        Item {
            id: cross
            readonly property int cx: Math.floor(selector.hue * rainbow.width / 239)
            readonly property int cy: Math.floor((240 - selector.sat) * (rainbow.height - 1) / 240)
            x: 1; y: 1
            width: rainbow.width
            height: rainbow.height
            clip: true
            visible: !rainbowArea.pressed

            Rectangle { x: cross.cx - 9; y: cross.cy - 1; width: 5; height: 3; color: "#000000" }
            Rectangle { x: cross.cx + 5; y: cross.cy - 1; width: 5; height: 3; color: "#000000" }
            Rectangle { x: cross.cx - 1; y: cross.cy - 9; width: 3; height: 5; color: "#000000" }
            Rectangle { x: cross.cx - 1; y: cross.cy + 5; width: 3; height: 5; color: "#000000" }
        }
        MouseArea {
            id: rainbowArea
            x: 1; y: 1
            width: rainbow.width
            height: rainbow.height

            function pick(mouse) {
                var px = Math.max(0, Math.min(width - 1, mouse.x)), py = Math.max(0, Math.min(height - 1, mouse.y))
                selector.setHls(Math.floor(px * 239 / (width - 1)), 240 - Math.floor(py * 240 / (height - 1)), selector.lum)
            }
            onPressed: (mouse) => pick(mouse)
            onPositionChanged: (mouse) => pick(mouse)
        }
    }

    // Luminosity, from black at the bottom to white at the top.
    Rectangle {
        x: lumBar.x - 1; y: lumBar.y - 1; width: lumBar.width + 2; height: lumBar.height + 2
        color: "#000000"
    }
    Item {
        id: lumBar
        x: Theme.dluX(130); y: Theme.dluY(4); width: Theme.dluX(8); height: Theme.dluY(112)
        clip: true

        Repeater {
            model: 31

            Rectangle {
                required property int index
                readonly property int level: index * 8
                // The top of the band for a level, measured from the bar's top.
                function topOf(value) {
                    return value >= 240 ? 0 : value <= 0 ? lumBar.height - 4
                         : Math.floor(((lumBar.height + 4) * 240 - (value + 8) * lumBar.height) / 240)
                }
                y: index === 30 ? 0 : topOf(level)
                width: lumBar.width
                height: (index === 0 ? lumBar.height : topOf(level - 8)) - y
                color: selector.hex(selector.rgbOf(selector.hue, index === 30 ? 240 : level, selector.sat))
            }
        }
    }
    Item {
        id: lumArrow
        readonly property int reach: 6
        x: lumBar.x + lumBar.width + 1 + 2
        y: lumBar.y + Math.floor((240 - selector.lum) * (lumBar.height - 1) / 240) - reach

        Repeater {
            model: 7

            Rectangle {
                required property int index
                x: index
                y: lumArrow.reach - index
                width: 1
                height: 2 * index + 1
                color: "#000000"

                Rectangle {
                    visible: parent.index > 0 && parent.index < 6
                    y: 1
                    width: 1
                    height: parent.height - 2
                    color: "#ffffff"
                }
            }
        }
    }
    MouseArea {
        x: lumBar.x; y: lumBar.y
        width: lumBar.width + 1 + 9
        height: lumBar.height

        function pick(mouse) {
            var py = Math.max(0, Math.min(height - 1, mouse.y))
            selector.setHls(selector.hue, selector.sat, 240 - Math.floor(py * 240 / (height - 1)))
        }
        onPressed: (mouse) => pick(mouse)
        onPositionChanged: (mouse) => pick(mouse)
    }

    // The colour, and the nearest one the screen shows without mixing dots;
    // on today's screens the two are the same.
    Rectangle {
        x: Theme.dluX(4); y: Theme.dluY(124); width: Theme.dluX(42); height: Theme.dluY(26)
        color: "#000000"
        Rectangle { x: 1; y: 1; width: parent.width - 2; height: parent.height - 2; color: selector.current }
    }
    Label { x: Theme.dluX(25) - width; y: Theme.dluY(152); width: implicitWidth; height: implicitHeight; text: "Color|"; mnemonics: false }
    Label { x: Theme.dluX(25); y: Theme.dluY(152); width: implicitWidth; height: implicitHeight; text: "S&olid" }

    component Number: EditField {
        width: Theme.dluX(18)
        height: Theme.dluY(12)
        maximumLength: 3
    }
    Repeater {
        model: [["H&ue:", 68, 126], ["&Sat:", 68, 140], ["&Lum:", 68, 154], ["&Red:", 120, 126], ["&Green:", 120, 140], ["&Blue:", 120, 154]]

        Label {
            required property var modelData
            x: Theme.dluX(modelData[1]) - width
            y: Theme.dluY(modelData[2])
            width: implicitWidth
            height: implicitHeight
            text: modelData[0]
        }
    }
    Number { id: hueField; x: Theme.dluX(70); y: Theme.dluY(124); mnemonic: "u"; onTextChanged: if (activeFocus) selector.typed(0) }
    Number { id: satField; x: Theme.dluX(70); y: Theme.dluY(138); mnemonic: "s"; onTextChanged: if (activeFocus) selector.typed(1) }
    Number { id: lumField; x: Theme.dluX(70); y: Theme.dluY(152); mnemonic: "l"; onTextChanged: if (activeFocus) selector.typed(2) }
    Number { id: redField; x: Theme.dluX(122); y: Theme.dluY(124); mnemonic: "r"; onTextChanged: if (activeFocus) selector.typed(3) }
    Number { id: greenField; x: Theme.dluX(122); y: Theme.dluY(138); mnemonic: "g"; onTextChanged: if (activeFocus) selector.typed(4) }
    Number { id: blueField; x: Theme.dluX(122); y: Theme.dluY(152); mnemonic: "b"; onTextChanged: if (activeFocus) selector.typed(5) }
    Repeater {
        model: 6

        SpinArrow {
            id: arrow
            required property int index
            x: Theme.dluX(index < 3 ? 88 : 140)
            y: Theme.dluY(124 + (index % 3) * 14)
            width: Theme.dluX(7)
            height: Theme.dluY(12)
            onStepped: (direction, page) => selector.step(index, arrow, direction, page)
            onFinished: selector.fields[index].selectAll()
        }
    }

    PushButton {
        id: addButton
        x: Theme.dluX(4); y: Theme.dluY(174); width: Theme.dluX(45); height: Theme.dluY(14)
        text: "&Add Color"
        onClicked: selector.addColor(selector.current)
    }
    PushButton {
        id: closeButton
        x: Theme.dluX(52); y: Theme.dluY(174); width: Theme.dluX(45); height: Theme.dluY(14)
        text: "&Close"
        isDefault: !selector.buttonFocused
        onClicked: selector.close()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(100); y: Theme.dluY(174); width: Theme.dluX(45); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
