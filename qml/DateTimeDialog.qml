import QtQuick
import Win31DE

// Control Panel's Date/Time item. The fields follow the country's date order
// and keep ticking while the box is open. A change is held as a difference
// from the computer's clock, which is set when OK is chosen.
DialogWindow {
    id: dialog

    property real offset: 0                 // milliseconds the clock shown is ahead
    property var shown: new Date()
    property string dateOrder: "MDY"
    property string dateSeparator: "/"
    property string timeSeparator: ":"
    property bool twelveHour: true
    property bool longYear: false
    property bool monthZero: false
    property bool dayZero: false
    property bool hourZero: false
    property string amText: "AM"
    property string pmText: "PM"
    property string dateFocus: "month"      // the field each arrow steps
    property string timeFocus: "hour"

    readonly property int digitWidth: Math.ceil(Theme.dialogMetrics.advanceWidth("0"))
    readonly property int separatorWidth: Math.ceil(Theme.dialogMetrics.advanceWidth(dateSeparator)) + 4
    readonly property int colonWidth: Math.ceil(Theme.dialogMetrics.advanceWidth(timeSeparator)) + 4
    readonly property var dateFields: {
        var map = { M: monthField, D: dayField, Y: yearField }
        var fields = []
        for (var i = 0; i < dateOrder.length; ++i)
            fields.push(map[dateOrder.charAt(i)])
        return fields
    }

    function show() {
        readFormats()
        offset = 0
        dateFocus = dateFields[0].name
        timeFocus = "hour"
        tick(true)
        open()
    }
    function readFormats() {
        var locale = Qt.locale()
        var plain = locale.name === "C"
        var date = plain ? "M/d/yy" : locale.dateFormat(Locale.ShortFormat)
        var time = (plain ? "h:mm:ss AP" : locale.timeFormat(Locale.LongFormat)).replace(/'[^']*'/g, "")
        var places = [["D", date.indexOf("d")], ["M", date.indexOf("M")], ["Y", date.indexOf("y")]]
        places.sort(function (a, b) { return a[1] - b[1] })
        dateOrder = places[0][1] < 0 ? "MDY" : places[0][0] + places[1][0] + places[2][0]
        var between = date.match(/[dMy]+([^dMy]+)[dMy]/)
        dateSeparator = between ? between[1].trim().charAt(0) || "/" : "/"
        longYear = date.indexOf("yyyy") >= 0
        monthZero = date.indexOf("MM") >= 0
        dayZero = date.indexOf("dd") >= 0
        twelveHour = /[aA]/.test(time)
        hourZero = /hh|HH/.test(time)
        var colon = time.match(/[hH]+([^hHmsaAtz]+)m/)
        timeSeparator = colon ? colon[1].trim().charAt(0) || ":" : ":"
        amText = locale.amText !== "" ? locale.amText : "AM"
        pmText = locale.pmText !== "" ? locale.pmText : "PM"
    }
    function pad(value, zero) { return zero && value < 10 ? "0" + value : "" + value }
    function daysIn(year, month) { return new Date(year, month, 0).getDate() }   // month 1 to 12
    function value(name) {
        var d = shown
        return name === "month" ? d.getMonth() + 1 : name === "day" ? d.getDate()
             : name === "year" ? d.getFullYear() : name === "hour" ? d.getHours()
             : name === "minute" ? d.getMinutes() : d.getSeconds()
    }
    function text(name) {
        var v = value(name)
        if (name === "month") return pad(v, monthZero)
        if (name === "day") return pad(v, dayZero)
        if (name === "year") return longYear ? "" + v : pad(v % 100, true)
        if (name === "hour") return pad(twelveHour ? (v % 12 === 0 ? 12 : v % 12) : v, hourZero)
        return pad(v, true)
    }
    function limits(name) {
        return name === "month" ? [1, 12] : name === "day" ? [1, daysIn(value("year"), value("month"))]
             : name === "year" ? [1980, 2099] : name === "hour" ? [0, 23] : [0, 59]
    }
    function field(name) {
        var all = [monthField, dayField, yearField, hourField, minuteField, secondField]
        for (var i = 0; i < all.length; ++i) {
            if (all[i].name === name)
                return all[i]
        }
        return null
    }
    // Sets one part of the clock shown, keeping the rest.
    function setValue(name, v) {
        var d = new Date(Date.now() + offset)
        var parts = { year: d.getFullYear(), month: d.getMonth() + 1, day: d.getDate(),
                      hour: d.getHours(), minute: d.getMinutes(), second: d.getSeconds() }
        parts[name] = v
        parts.day = Math.min(parts.day, daysIn(parts.year, parts.month))
        var target = new Date(parts.year, parts.month - 1, parts.day, parts.hour, parts.minute,
                              parts.second, d.getMilliseconds())
        offset = target.getTime() - Date.now()
        shown = target
    }
    // What was typed, as a value for the clock, or -1 if it cannot be one.
    function typed(name, entry) {
        if (!/^[0-9]+$/.test(entry))
            return -1
        var v = parseInt(entry, 10)
        if (name === "year" && !longYear)
            v += v < 80 ? 2000 : 1900
        if (name === "hour" && twelveHour) {
            if (v < 1 || v > 12)
                return -1
            v = v % 12 + (value("hour") >= 12 ? 12 : 0)
        }
        var range = limits(name)
        return v >= range[0] && v <= range[1] ? v : -1
    }
    // The arrows go round from one end of a field's range to the other.
    function step(name, direction, page) {
        var target = field(name)
        if (name === "ampm") {
            setValue("hour", (value("hour") + 12) % 24)
        } else {
            var range = limits(name)
            var size = !page ? 1 : name === "month" ? 4 : name === "year" ? 10 : 5
            var v = value(name) + direction * size
            if (v > range[1]) v = range[0]
            else if (v < range[0]) v = range[1]
            setValue(name, v)
        }
        tick(true)
        if (name === "ampm")
            ampmField.forceActiveFocus()
        else if (target)
            target.forceActiveFocus()
    }
    // Shows the clock again. A field being typed in is left alone unless
    // `all` is set.
    function tick(all) {
        shown = new Date(Date.now() + offset)
        var fields = [monthField, dayField, yearField, hourField, minuteField, secondField]
        for (var i = 0; i < fields.length; ++i) {
            if (all || !fields[i].typing)
                fields[i].show()
        }
    }
    function fieldX(target) {
        var x = Theme.dluX(8)
        for (var i = 0; i < dateFields.length; ++i) {
            if (dateFields[i] === target)
                return x
            x += dateFields[i].width + separatorWidth
        }
        return x
    }

    title: "Date & Time"
    clientWidth: Theme.dluX(141)
    clientHeight: Theme.dluY(66)
    focusChain: dateFields.concat([hourField, minuteField, secondField, ampmField, okButton, cancelButton, helpButton])
    initialFocus: dateFields[0]
    onAccepted: {
        tick(true)
        if (Math.abs(offset) >= 1000)
            desktopServices.adjustClock(Math.round(offset))
        close()
    }
    onRejected: close()

    Timer {
        interval: 950
        repeat: true
        running: dialog.visible
        onTriggered: dialog.tick(false)
    }
    Connections {
        target: desktopServices
        function onClockFailed(reason) {
            failureBox.ask("Control Panel", "Windows cannot change the date and time.\n\n" + reason, ["OK"], null)
        }
    }
    MessageDialog { id: failureBox }

    // One number of the date or the time.
    component NumberField: FocusScope {
        id: number

        property string name: ""
        property bool inDate: true
        property int digits: 2
        property string mnemonic: ""
        property bool typing: false

        function show() {
            typing = false
            input.text = dialog.text(name)
            if (activeFocus)
                input.selectAll()
        }

        width: digits * dialog.digitWidth + 3
        height: Theme.dluY(9)
        onActiveFocusChanged: {
            if (activeFocus) {
                if (inDate) dialog.dateFocus = name
                else dialog.timeFocus = name
                input.selectAll()
            } else {
                show()
                input.deselect()
            }
        }

        HoverHandler { cursorShape: Qt.IBeamCursor }
        TextInput {
            id: input
            anchors.fill: parent
            focus: true
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            font: Theme.dialogFont
            color: Theme.windowText
            selectionColor: Theme.highlight
            selectedTextColor: Theme.highlightText
            renderType: TextInput.NativeRendering
            selectByMouse: true
            maximumLength: number.digits
            validator: RegularExpressionValidator { regularExpression: /[0-9]*/ }
            onTextEdited: {
                number.typing = true
                var v = dialog.typed(number.name, text)
                if (v >= 0)
                    dialog.setValue(number.name, v)
            }
            Keys.onPressed: (event) => {
                if (!(event.modifiers & Qt.AltModifier) || event.key < Qt.Key_A || event.key > Qt.Key_Z)
                    return
                dialog.activateMnemonic(String.fromCharCode(event.key).toLowerCase())
                event.accepted = true
            }
        }
        ShaderEffectSource {
            visible: Theme.pixelFonts
            sourceItem: input
            x: 1
            width: input.width
            height: input.height
            smooth: false
        }
    }

    GroupBox {
        x: Theme.dluX(4); y: Theme.dluY(4); width: Theme.dluX(82); height: Theme.dluY(26)
        text: "&Date"
    }
    NumberField {
        id: monthField
        name: "month"
        x: dialog.fieldX(monthField); y: Theme.dluY(18)
        mnemonic: dialog.dateFields[0] === monthField ? "d" : ""
    }
    NumberField {
        id: dayField
        name: "day"
        x: dialog.fieldX(dayField); y: Theme.dluY(18)
        mnemonic: dialog.dateFields[0] === dayField ? "d" : ""
    }
    NumberField {
        id: yearField
        name: "year"
        digits: dialog.longYear ? 4 : 2
        x: dialog.fieldX(yearField); y: Theme.dluY(18)
        mnemonic: dialog.dateFields[0] === yearField ? "d" : ""
    }
    Repeater {
        model: 2

        Label {
            required property int index
            x: dialog.dateFields[index].x + dialog.dateFields[index].width
               + Math.floor((dialog.separatorWidth - width) / 2)
            y: Theme.dluY(18) + Math.floor((Theme.dluY(9) - height) / 2)
            width: implicitWidth
            height: implicitHeight
            text: dialog.dateSeparator
            mnemonics: false
        }
    }
    SpinArrow {
        x: Theme.dluX(74); y: Theme.dluY(16); width: Theme.dluX(7); height: Theme.dluY(12)
        onStepped: (direction, page) => dialog.step(dialog.dateFocus, direction, page)
    }

    GroupBox {
        x: Theme.dluX(4); y: Theme.dluY(36); width: Theme.dluX(82); height: Theme.dluY(26)
        text: "&Time"
    }
    NumberField {
        id: hourField
        name: "hour"
        inDate: false
        mnemonic: "t"
        x: Theme.dluX(8); y: Theme.dluY(50)
    }
    Label {
        x: hourField.x + hourField.width + Math.floor((dialog.colonWidth - width) / 2)
        y: Theme.dluY(50) + Math.floor((Theme.dluY(9) - height) / 2)
        width: implicitWidth; height: implicitHeight
        text: dialog.timeSeparator
        mnemonics: false
    }
    NumberField {
        id: minuteField
        name: "minute"
        inDate: false
        x: hourField.x + hourField.width + dialog.colonWidth; y: Theme.dluY(50)
    }
    Label {
        x: minuteField.x + minuteField.width + Math.floor((dialog.colonWidth - width) / 2)
        y: Theme.dluY(50) + Math.floor((Theme.dluY(9) - height) / 2)
        width: implicitWidth; height: implicitHeight
        text: dialog.timeSeparator
        mnemonics: false
    }
    NumberField {
        id: secondField
        name: "second"
        inDate: false
        x: minuteField.x + minuteField.width + dialog.colonWidth; y: Theme.dluY(50)
    }
    // Morning or afternoon, for countries that count twelve hours.
    Item {
        id: ampmField
        visible: dialog.twelveHour
        x: secondField.x + secondField.width + 4; y: Theme.dluY(50)
        width: Math.ceil(Math.max(Theme.dialogMetrics.advanceWidth(dialog.amText),
                                  Theme.dialogMetrics.advanceWidth(dialog.pmText))) + 5
        height: Theme.dluY(9)
        onActiveFocusChanged: if (activeFocus) dialog.timeFocus = "ampm"
        Keys.onPressed: (event) => {
            var afternoon = dialog.value("hour") >= 12
            if (event.key === Qt.Key_Up || event.key === Qt.Key_Down
                    || (event.key === Qt.Key_A && afternoon) || (event.key === Qt.Key_P && !afternoon)) {
                if (event.modifiers & Qt.AltModifier)
                    return
                dialog.step("ampm", 1, false)
                event.accepted = true
            }
        }

        Rectangle {
            anchors.fill: parent
            color: ampmField.activeFocus ? Theme.highlight : "transparent"
        }
        Label {
            x: 2
            y: Math.floor((parent.height - height) / 2)
            width: implicitWidth; height: implicitHeight
            text: dialog.value("hour") >= 12 ? dialog.pmText : dialog.amText
            mnemonics: false
            color: ampmField.activeFocus ? Theme.highlightText : Theme.windowText
        }
        MouseArea { anchors.fill: parent; onPressed: ampmField.forceActiveFocus() }
    }
    SpinArrow {
        x: Theme.dluX(74); y: Theme.dluY(48); width: Theme.dluX(7); height: Theme.dluY(12)
        onStepped: (direction, page) => dialog.step(dialog.timeFocus, direction, page)
    }

    PushButton {
        id: okButton
        x: Theme.dluX(95); y: Theme.dluY(4); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(95); y: Theme.dluY(20); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(95); y: Theme.dluY(40); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
