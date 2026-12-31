import QtQuick
import Win31DE

// Control Panel's Desktop item. Apart from the cursor blink rate, which is
// tried as the bar moves, nothing changes until OK.
DialogWindow {
    id: dialog

    property int originalBlink: 530
    property bool tile: false
    readonly property var savers: ["(None)", "Blank Screen", "Marquee", "Mystify", "Starfield Simulation"]
    readonly property bool saverChosen: saverCombo.currentIndex > 0

    function show() {
        originalBlink = Config.cursorBlinkRate
        refreshPatterns(Config.patternNamed(Config.pattern))
        fastSwitch.checked = Config.coolSwitch
        saverCombo.currentIndex = Math.max(0, savers.indexOf(Config.screenSaver))
        delayField.text = String(Math.max(1, Math.round(Config.screenSaveTimeOut / 60)))
        var papers = settings.wallpapers()
        papers.sort(function (a, b) { return a.toLowerCase().localeCompare(b.toLowerCase()) })
        wallCombo.model = ["(None)"].concat(papers)
        wallCombo.editText = Config.wallpaper === "" ? "(None)" : Config.wallpaper
        tile = Config.tileWallpaper
        spacingField.text = String(Config.iconSpacing)
        wrapBox.checked = Config.iconTitleWrap
        gridField.text = String(Config.gridGranularity)
        borderField.text = String(Config.borderWidth)
        open()
    }
    function refreshPatterns(select) {
        var names = ["(None)"].concat(Config.patternNames())
        patternCombo.model = names
        patternCombo.currentIndex = Math.max(0, names.indexOf(select))
    }
    function number(field) { return /^\s*\d+\s*$/.test(field.text) ? parseInt(field.text, 10) : -1 }
    // The arrows beside a number: one at a time, five with the right button,
    // stopping at the ends of the range.
    function step(field, low, high, direction, page) {
        var value = number(field)
        if (value < 0)
            value = low
        field.text = String(Math.max(low, Math.min(high, value + direction * (page ? 5 : 1))))
        field.forceActiveFocus()
    }
    function complain(field, message, low, high) {
        messageBox.ask("Control Panel", message.replace("%1", low).replace("%2", high), ["OK"], function () {
            field.forceActiveFocus()
            field.selectAll()
        })
    }
    function scrollBlink(action, position) {
        var rate = Config.cursorBlinkRate
        if (action === "lineLeft") rate += 20
        else if (action === "lineRight") rate -= 20
        else if (action === "pageLeft") rate += 250
        else if (action === "pageRight") rate -= 250
        else if (action === "thumb") rate = 1400 - position
        else if (action === "top") rate = 1200
        else if (action === "bottom") rate = 200
        Config.cursorBlinkRate = Math.max(200, Math.min(1200, rate))
    }

    title: "Desktop"
    clientWidth: Theme.dluX(200)
    clientHeight: Theme.dluY(208)
    focusChain: [patternCombo, editPatternButton, fastSwitch, saverCombo, delayField, testButton, setupButton,
                 wallCombo, centerRadio, tileRadio, spacingField, wrapBox, blinkBar, gridField, borderField,
                 okButton, cancelButton, helpButton]
    initialFocus: patternCombo
    onAccepted: {
        var delay = number(delayField)
        var border = number(borderField)
        var grid = number(gridField)
        var spacing = number(spacingField)
        if (delay < 1 || delay > 99)
            return complain(delayField, "Specify a value for the Screen Saver Delay between %1 and %2.", 1, 99)
        if (border < 1 || border > 50)
            return complain(borderField, "Specify a value for the Border Width between %1 and %2.", 1, 50)
        if (grid < 0 || grid > 49)
            return complain(gridField, "Grid Granularity entry must be between %1 and %2.", 0, 49)
        if (spacing < 32 || spacing > 512)
            return complain(spacingField, "Specify a value for Icon Spacing between %1 and %2.", 32, 512)
        var paper = wallCombo.editText.trim()
        if (paper === "")
            paper = "(None)"
        if (paper !== "(None)" && settings.wallpaperUrl(paper) === "") {
            messageBox.ask("Control Panel", "Control Panel cannot find the selected wallpaper.\n\n"
                           + "Make sure the path and filename are correct.", ["OK"], function () {
                wallCombo.forceActiveFocus()
            })
            return
        }

        var name = patternCombo.currentText
        Config.pattern = name === "(None)" ? "(None)" : Config.patternValue(name)
        Config.coolSwitch = fastSwitch.checked
        Config.screenSaver = saverCombo.currentText
        Config.screenSaveTimeOut = delay * 60
        Config.wallpaper = paper
        Config.tileWallpaper = tile
        Config.iconSpacing = spacing
        Config.iconTitleWrap = wrapBox.checked
        Config.gridGranularity = grid
        Config.borderWidth = border
        Config.save("Desktop", "Pattern", Config.pattern)
        Config.save("Windows", "CoolSwitch", Config.coolSwitch)
        Config.save("Windows", "ScreenSaver", Config.screenSaver)
        Config.save("Windows", "ScreenSaveTimeOut", Config.screenSaveTimeOut)
        Config.save("Desktop", "Wallpaper", Config.wallpaper)
        Config.save("Desktop", "TileWallpaper", Config.tileWallpaper)
        Config.save("Desktop", "IconSpacing", Config.iconSpacing)
        Config.save("Desktop", "IconTitleWrap", Config.iconTitleWrap)
        Config.save("Desktop", "GridGranularity", Config.gridGranularity)
        Config.save("Windows", "BorderWidth", Config.borderWidth)
        Config.save("Windows", "CursorBlinkRate", Config.cursorBlinkRate)
        close()
    }
    onRejected: {
        Config.cursorBlinkRate = originalBlink
        close()
    }

    MessageDialog { id: messageBox }
    PatternDialog {
        id: patternDialog
        onChosen: (name) => dialog.refreshPatterns(name)
        onClosed: dialog.refreshPatterns(patternCombo.currentText)
    }
    SaverSetupDialog { id: saverSetup }

    GroupBox { x: Theme.dluX(4); y: Theme.dluY(6); width: Theme.dluX(130); height: Theme.dluY(40); text: "Pattern" }
    Label { x: Theme.dluX(10); y: Theme.dluY(18); width: implicitWidth; height: implicitHeight; text: "&Name:" }
    ComboBox {
        id: patternCombo
        x: Theme.dluX(32); y: Theme.dluY(16); width: Theme.dluX(90)
        mnemonic: "n"
    }
    PushButton {
        id: editPatternButton
        x: Theme.dluX(44); y: Theme.dluY(30); width: Theme.dluX(60); height: Theme.dluY(14)
        text: "Edit &Pattern..."
        onClicked: patternDialog.show(patternCombo.currentText)
    }

    GroupBox { x: Theme.dluX(4); y: Theme.dluY(48); width: Theme.dluX(130); height: Theme.dluY(27); text: "Applications" }
    CheckBox {
        id: fastSwitch
        x: Theme.dluX(10); y: Theme.dluY(61); width: implicitWidth; height: Theme.dluY(9)
        text: "Fast \"A&lt+Tab\" Switching"
    }

    GroupBox { x: Theme.dluX(4); y: Theme.dluY(77); width: Theme.dluX(192); height: Theme.dluY(40); text: "Screen Saver" }
    Label { x: Theme.dluX(10); y: Theme.dluY(90); width: implicitWidth; height: implicitHeight; text: "N&ame:" }
    ComboBox {
        id: saverCombo
        x: Theme.dluX(32); y: Theme.dluY(89); width: Theme.dluX(90)
        mnemonic: "a"
        model: dialog.savers
        onActivated: {
            if (dialog.saverChosen && dialog.number(delayField) <= 0)
                delayField.text = "2"
        }
    }
    Label { x: Theme.dluX(9); y: Theme.dluY(105); width: implicitWidth; height: implicitHeight; text: "&Delay:" }
    EditField {
        id: delayField
        x: Theme.dluX(57); y: Theme.dluY(103); width: Theme.dluX(24); height: Theme.dluY(12)
        mnemonic: "d"
        maximumLength: 2
    }
    SpinArrow {
        x: Theme.dluX(81); y: Theme.dluY(103); width: Theme.dluX(7); height: Theme.dluY(12)
        onStepped: (direction, page) => dialog.step(delayField, 1, 99, direction, page)
        onFinished: delayField.selectAll()
    }
    Label { x: Theme.dluX(92); y: Theme.dluY(105); width: implicitWidth; height: implicitHeight; text: "Minutes" }
    PushButton {
        id: testButton
        x: Theme.dluX(146); y: Theme.dluY(84); width: Theme.dluX(44); height: Theme.dluY(14)
        text: "T&est"
        enabled: dialog.saverChosen
        onClicked: WindowManager.saver.start(saverCombo.currentText)
    }
    PushButton {
        id: setupButton
        x: Theme.dluX(146); y: Theme.dluY(101); width: Theme.dluX(44); height: Theme.dluY(14)
        text: "Set&up..."
        enabled: dialog.saverChosen
        onClicked: saverSetup.show(saverCombo.currentText)
    }

    GroupBox { x: Theme.dluX(4); y: Theme.dluY(119); width: Theme.dluX(94); height: Theme.dluY(40); text: "Wallpaper" }
    Label { x: Theme.dluX(10); y: Theme.dluY(133); width: implicitWidth; height: implicitHeight; text: "&File:" }
    ComboBox {
        id: wallCombo
        x: Theme.dluX(32); y: Theme.dluY(131); width: Theme.dluX(62)
        mnemonic: "f"
        editable: true
    }
    RadioButton {
        id: centerRadio
        x: Theme.dluX(11); y: Theme.dluY(145); width: implicitWidth; height: Theme.dluY(12)
        text: "&Center"
        checked: !dialog.tile
        onClicked: dialog.tile = false
    }
    RadioButton {
        id: tileRadio
        x: Theme.dluX(54); y: Theme.dluY(145); width: implicitWidth; height: Theme.dluY(12)
        text: "&Tile"
        checked: dialog.tile
        onClicked: dialog.tile = true
    }

    GroupBox { x: Theme.dluX(102); y: Theme.dluY(119); width: Theme.dluX(94); height: Theme.dluY(40); text: "Icons" }
    Label { x: Theme.dluX(107); y: Theme.dluY(133); width: implicitWidth; height: implicitHeight; text: "&Spacing:" }
    EditField {
        id: spacingField
        x: Theme.dluX(142); y: Theme.dluY(131); width: Theme.dluX(18); height: Theme.dluY(12)
        mnemonic: "s"
        maximumLength: 3
    }
    SpinArrow {
        x: Theme.dluX(160); y: Theme.dluY(131); width: Theme.dluX(7); height: Theme.dluY(12)
        onStepped: (direction, page) => dialog.step(spacingField, 32, 512, direction, page)
        onFinished: spacingField.selectAll()
    }
    Label { x: Theme.dluX(172); y: Theme.dluY(133); width: implicitWidth; height: implicitHeight; text: "Pixels" }
    CheckBox {
        id: wrapBox
        x: Theme.dluX(106); y: Theme.dluY(145); width: implicitWidth; height: Theme.dluY(9)
        text: "&Wrap Title"
    }

    GroupBox { x: Theme.dluX(4); y: Theme.dluY(162); width: Theme.dluX(94); height: Theme.dluY(42); text: "Sizing Grid" }
    Label { x: Theme.dluX(8); y: Theme.dluY(176); width: implicitWidth; height: implicitHeight; text: "&Granularity:" }
    EditField {
        id: gridField
        x: Theme.dluX(66); y: Theme.dluY(174); width: Theme.dluX(18); height: Theme.dluY(12)
        mnemonic: "g"
        maximumLength: 2
    }
    SpinArrow {
        x: Theme.dluX(84); y: Theme.dluY(174); width: Theme.dluX(7); height: Theme.dluY(12)
        onStepped: (direction, page) => dialog.step(gridField, 0, 49, direction, page)
        onFinished: gridField.selectAll()
    }
    Label { x: Theme.dluX(8); y: Theme.dluY(190); width: implicitWidth; height: implicitHeight; text: "&Border Width:" }
    EditField {
        id: borderField
        x: Theme.dluX(66); y: Theme.dluY(188); width: Theme.dluX(18); height: Theme.dluY(12)
        mnemonic: "b"
        maximumLength: 2
    }
    SpinArrow {
        x: Theme.dluX(84); y: Theme.dluY(188); width: Theme.dluX(7); height: Theme.dluY(12)
        onStepped: (direction, page) => dialog.step(borderField, 1, 50, direction, page)
        onFinished: borderField.selectAll()
    }

    GroupBox {
        x: Theme.dluX(102); y: Theme.dluY(162); width: Theme.dluX(94); height: Theme.dluY(42)
        text: "Cursor Blink &Rate"
    }
    Label { x: Theme.dluX(104); y: Theme.dluY(178); width: implicitWidth; height: implicitHeight; text: "Slow" }
    Label { x: Theme.dluX(175) - width; y: Theme.dluY(178); width: implicitWidth; height: implicitHeight; text: "Fast" }
    SliderBar {
        id: blinkBar
        x: Theme.dluX(104); y: Theme.dluY(187); width: Theme.dluX(71); height: Theme.dluY(10)
        mnemonic: "r"
        minimum: 200
        maximum: 1200
        value: 1400 - Config.cursorBlinkRate
        onScrolled: (action, position) => dialog.scrollBlink(action, position)
    }
    // A cursor blinking at the rate chosen.
    Rectangle {
        id: sampleCursor
        property bool lit: true
        x: Theme.dluX(184); y: Theme.dluY(181); width: Math.max(1, Theme.dluX(1)); height: Theme.dluY(8)
        color: lit ? Qt.rgba(1 - Theme.window.r, 1 - Theme.window.g, 1 - Theme.window.b, 1) : Theme.window

        Timer {
            interval: Config.cursorBlinkRate
            repeat: true
            running: dialog.visible
            onTriggered: sampleCursor.lit = !sampleCursor.lit
        }
    }

    PushButton {
        id: okButton
        x: Theme.dluX(154); y: Theme.dluY(3); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(154); y: Theme.dluY(20); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(154); y: Theme.dluY(40); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
