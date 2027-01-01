pragma Singleton
import QtQuick

// Everything Control Panel sets other than the colours (see Theme): the
// desktop's pattern and wallpaper, icon and window metrics, the screen saver,
// and how the mouse and keyboard behave. Values load from the settings file
// when the desktop starts; a change takes effect at once, and `save` writes
// it back under the section and key WIN.INI used for it.
QtObject {
    id: config

    // [Desktop]
    property string pattern: settings.text("Desktop", "Pattern", "(None)")     // eight row values, or "(None)"
    property string wallpaper: settings.text("Desktop", "Wallpaper", "(None)") // name, path, or "(None)"
    property bool tileWallpaper: settings.flag("Desktop", "TileWallpaper", false)
    property int gridGranularity: limited(settings.number("Desktop", "GridGranularity", 0), 0, 49)
    property int iconSpacing: limited(settings.number("Desktop", "IconSpacing", 75), 32, 512)
    property bool iconTitleWrap: settings.flag("Desktop", "IconTitleWrap", true)

    // [Windows]
    property int borderWidth: limited(settings.number("Windows", "BorderWidth", 3), 1, 50)
    property bool coolSwitch: settings.flag("Windows", "CoolSwitch", true)
    property int cursorBlinkRate: limited(settings.number("Windows", "CursorBlinkRate", 530), 200, 1200)
    property int doubleClickSpeed: limited(settings.number("Windows", "DoubleClickSpeed", 500), 100, 900)
    property bool swapMouseButtons: settings.flag("Windows", "SwapMouseButtons", false)
    property int mouseTracking: limited(settings.number("Windows", "MouseTracking", 2), 0, 6)
    property bool mouseTrails: settings.flag("Windows", "MouseTrails", false)
    property bool tapToClick: settings.flag("Windows", "TapToClick", false)
    property int keyboardSpeed: limited(settings.number("Windows", "KeyboardSpeed", 31), 0, 31)
    property int keyboardDelay: limited(settings.number("Windows", "KeyboardDelay", 2), 0, 3)
    property string screenSaver: settings.text("Windows", "ScreenSaver", "(None)")
    property int screenSaveTimeOut: limited(settings.number("Windows", "ScreenSaveTimeOut", 120), 0, 5940)   // seconds

    readonly property bool hasPattern: patternRows(pattern) !== ""
    // The pattern as an eight by eight picture, for tiling: its dots in the
    // Window Text colour on the Desktop colour.
    readonly property string patternSource: "image://pattern/" + String(Theme.windowText).slice(1) + "/"
                                            + String(Theme.desktop).slice(1) + "/" + patternRows(pattern)
    // What key repeat comes to for applications: characters a second.
    readonly property int repeatRate: {
        var code = 31 - keyboardSpeed
        return Math.max(1, Math.round(240 / ((8 + (code & 7)) * (1 << (code >> 3)))))
    }
    readonly property int repeatDelay: 250 * (keyboardDelay + 1)

    function limited(value, low, high) { return Math.max(low, Math.min(high, value)) }
    // "" unless the text is eight numbers that are not all zero.
    function patternRows(text) {
        var parts = String(text).trim().split(/\s+/)
        if (parts.length !== 8)
            return ""
        var any = false
        for (var i = 0; i < 8; ++i) {
            if (!/^\d+$/.test(parts[i]) || parseInt(parts[i]) > 255)
                return ""
            any = any || parseInt(parts[i]) !== 0
        }
        return any ? parts.join(" ") : ""
    }
    function save(section, key, value) { settings.store(section, key, value) }

    // The named desktop patterns: eight rows of eight dots each, written as
    // eight numbers. These are the desktop's own drawings.
    readonly property var stockPatterns: [
        ["50% Gray", "170 85 170 85 170 85 170 85"],
        ["Boxes", "254 130 130 130 130 130 254 0"],
        ["Critters", "0 68 56 124 56 68 0 16"],
        ["Diamonds", "16 40 68 130 68 40 16 0"],
        ["Paisley", "24 36 74 82 68 56 1 0"],
        ["Pattern", "204 204 51 51 204 204 51 51"],
        ["Quilt", "129 66 36 24 24 36 66 129"],
        ["Scottie", "0 66 226 254 126 126 66 66"],
        ["Spinner", "8 24 248 31 24 16 0 0"],
        ["Thatches", "17 34 68 136 136 68 34 17"],
        ["Tulip", "40 124 124 56 16 146 84 56"],
        ["Waffle", "255 136 136 136 255 136 136 136"],
        ["Weave", "153 102 102 153 153 102 102 153"]
    ]
    property int patternsRevision: 0
    function patternNames() {
        patternsRevision
        var names = settings.keys("Patterns")
        names.sort(function (a, b) { return a.toLowerCase().localeCompare(b.toLowerCase()) })
        return names
    }
    function patternValue(name) { return patternRows(settings.text("Patterns", name, "")) }
    function storePattern(name, rows) {
        settings.store("Patterns", name, rows)
        patternsRevision++
    }
    function removePattern(name) {
        settings.remove("Patterns", name)
        patternsRevision++
    }
    // The name of the pattern with these rows, or "(None)".
    function patternNamed(rows) {
        var wanted = patternRows(rows)
        var names = patternNames()
        for (var i = 0; wanted !== "" && i < names.length; ++i) {
            if (patternValue(names[i]) === wanted)
                return names[i]
        }
        return "(None)"
    }

    // The snap applied to where windows are put and how large they are made.
    function snap(value) {
        var grid = gridGranularity * 8
        return grid > 1 ? Math.floor(value / grid) * grid : value
    }

    onKeyboardSpeedChanged: inputSettings.setKeyboard(keyboardSpeed, keyboardDelay)
    onKeyboardDelayChanged: inputSettings.setKeyboard(keyboardSpeed, keyboardDelay)
    onDoubleClickSpeedChanged: inputSettings.setDoubleClickTime(doubleClickSpeed)
    onCursorBlinkRateChanged: inputSettings.setCursorBlinkRate(cursorBlinkRate)
    onMouseTrackingChanged: inputSettings.setPointerSpeed(mouseTracking)
    onSwapMouseButtonsChanged: inputSettings.setSwapButtons(swapMouseButtons)
    onTapToClickChanged: inputSettings.setTapToClick(tapToClick)

    Component.onCompleted: {
        if (!settings.flag("Desktop", "PatternsListed", false)) {
            for (var i = 0; i < stockPatterns.length; ++i)
                settings.store("Patterns", stockPatterns[i][0], stockPatterns[i][1])
            settings.store("Desktop", "PatternsListed", true)
        }
        inputSettings.setKeyboard(keyboardSpeed, keyboardDelay)
        inputSettings.setDoubleClickTime(doubleClickSpeed)
        inputSettings.setCursorBlinkRate(cursorBlinkRate)
        inputSettings.setPointerSpeed(mouseTracking)
        inputSettings.setSwapButtons(swapMouseButtons)
        inputSettings.setTapToClick(tapToClick)
    }
}
