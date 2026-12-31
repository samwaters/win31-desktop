import QtQuick
import Win31DE

// Control Panel's Keyboard item: how long a key is held before it repeats,
// and how fast it then repeats. A change applies when the bar is let go, so
// it can be tried in the Test field; Cancel puts back what was there.
DialogWindow {
    id: dialog

    property int originalSpeed: 31
    property int originalDelay: 2
    property int speedPosition: 31      // 0 slow to 31 fast
    property int delayPosition: 1       // 0 long to 3 short

    function show() {
        originalSpeed = Config.keyboardSpeed
        originalDelay = Config.keyboardDelay
        speedPosition = Config.keyboardSpeed
        delayPosition = 3 - Config.keyboardDelay
        testField.text = ""
        open()
    }
    function moved(current, action, position, maximum) {
        var page = Math.floor((maximum + 1) / 4)
        if (action === "lineLeft") current -= 1
        else if (action === "lineRight") current += 1
        else if (action === "pageLeft") current -= page
        else if (action === "pageRight") current += page
        else if (action === "thumb") current = position
        else if (action === "top") current = 0
        else if (action === "bottom") current = maximum
        return Math.max(0, Math.min(maximum, current))
    }
    function apply() {
        Config.keyboardSpeed = speedPosition
        Config.keyboardDelay = 3 - delayPosition
        testField.text = ""
    }

    title: "Keyboard"
    clientWidth: Theme.dluX(170)
    clientHeight: Theme.dluY(116)
    focusChain: [delayBar, speedBar, testField, okButton, cancelButton, helpButton]
    initialFocus: delayBar
    onAccepted: {
        apply()
        Config.save("Windows", "KeyboardSpeed", Config.keyboardSpeed)
        Config.save("Windows", "KeyboardDelay", Config.keyboardDelay)
        close()
    }
    onRejected: {
        Config.keyboardSpeed = originalSpeed
        Config.keyboardDelay = originalDelay
        close()
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(6); width: Theme.dluX(120); height: Theme.dluY(103)
        text: "Keyboard Speed"
    }
    Label { x: Theme.dluX(10); y: Theme.dluY(17); width: implicitWidth; height: implicitHeight; text: "&Delay Before First Repeat" }
    Label { x: Theme.dluX(10); y: Theme.dluY(26); width: implicitWidth; height: implicitHeight; text: "Long" }
    Label { x: Theme.dluX(123) - width; y: Theme.dluY(26); width: implicitWidth; height: implicitHeight; text: "Short" }
    SliderBar {
        id: delayBar
        x: Theme.dluX(10); y: Theme.dluY(35); width: Theme.dluX(112); height: Theme.dluY(12)
        mnemonic: "d"
        minimum: 0
        maximum: 3
        value: dialog.delayPosition
        onScrolled: (action, position) => dialog.delayPosition = dialog.moved(dialog.delayPosition, action, position, 3)
        onReleased: dialog.apply()
    }
    Label { x: Theme.dluX(10); y: Theme.dluY(50); width: implicitWidth; height: implicitHeight; text: "&Repeat Rate" }
    Label { x: Theme.dluX(10); y: Theme.dluY(59); width: implicitWidth; height: implicitHeight; text: "Slow" }
    Label { x: Theme.dluX(122) - width; y: Theme.dluY(59); width: implicitWidth; height: implicitHeight; text: "Fast" }
    SliderBar {
        id: speedBar
        x: Theme.dluX(10); y: Theme.dluY(68); width: Theme.dluX(112); height: Theme.dluY(12)
        mnemonic: "r"
        minimum: 0
        maximum: 31
        value: dialog.speedPosition
        onScrolled: (action, position) => dialog.speedPosition = dialog.moved(dialog.speedPosition, action, position, 31)
        onReleased: dialog.apply()
    }
    Label { x: Theme.dluX(10); y: Theme.dluY(83); width: implicitWidth; height: implicitHeight; text: "&Test:" }
    EditField {
        id: testField
        x: Theme.dluX(10); y: Theme.dluY(93); width: Theme.dluX(112); height: Theme.dluY(12)
        mnemonic: "t"
    }

    PushButton {
        id: okButton
        x: Theme.dluX(130); y: Theme.dluY(10); width: Theme.dluX(36); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(130); y: Theme.dluY(28); width: Theme.dluX(36); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(130); y: Theme.dluY(48); width: Theme.dluX(36); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
