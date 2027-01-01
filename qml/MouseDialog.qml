import QtQuick
import Win31DE

// Control Panel's Mouse item. Changes take effect as they are made, so they
// can be tried; Cancel puts back what was there and OK keeps them.
DialogWindow {
    id: dialog

    property var original: ({})
    property bool testInverted: false
    readonly property int clickMin: 100
    readonly property int clickMax: 900

    function show() {
        original = { tracking: Config.mouseTracking, click: Config.doubleClickSpeed,
                     swap: Config.swapMouseButtons, trails: Config.mouseTrails, tap: Config.tapToClick }
        testInverted = false
        open()
    }
    function scrollTracking(action, position) {
        var speed = Config.mouseTracking
        if (action === "lineLeft") speed -= 1
        else if (action === "lineRight") speed += 1
        else if (action === "pageLeft") speed -= 3
        else if (action === "pageRight") speed += 3
        else if (action === "thumb") speed = position
        else if (action === "top") speed = 6
        else if (action === "bottom") speed = 0
        Config.mouseTracking = Math.max(0, Math.min(6, speed))
    }
    // The bar runs from slow to fast, the time from long to short.
    function scrollClick(action, position) {
        var range = clickMax - clickMin
        var speed = Config.doubleClickSpeed
        if (action === "lineLeft") speed += Math.floor(range / 50)
        else if (action === "lineRight") speed -= Math.floor(range / 50)
        else if (action === "pageLeft") speed += Math.floor(range / 5)
        else if (action === "pageRight") speed -= Math.floor(range / 5)
        else if (action === "thumb") speed = clickMax + clickMin - position
        else if (action === "top") speed = clickMin
        else if (action === "bottom") speed = clickMax
        Config.doubleClickSpeed = Math.max(clickMin, Math.min(clickMax, speed))
    }

    title: "Mouse"
    clientWidth: Theme.dluX(200)
    clientHeight: Theme.dluY(122)
    focusChain: [trackingBar, clickBar, swapBox, trailsBox, tapBox, okButton, cancelButton, helpButton]
    initialFocus: trackingBar
    onAccepted: {
        Config.save("Windows", "MouseTracking", Config.mouseTracking)
        Config.save("Windows", "DoubleClickSpeed", Config.doubleClickSpeed)
        Config.save("Windows", "SwapMouseButtons", Config.swapMouseButtons)
        Config.save("Windows", "MouseTrails", Config.mouseTrails)
        Config.save("Windows", "TapToClick", Config.tapToClick)
        close()
    }
    onRejected: {
        Config.mouseTracking = original.tracking
        Config.doubleClickSpeed = original.click
        Config.swapMouseButtons = original.swap
        Config.mouseTrails = original.trails
        Config.tapToClick = original.tap
        close()
    }

    GroupBox {
        x: Theme.dluX(4); y: Theme.dluY(4); width: Theme.dluX(96); height: Theme.dluY(36)
        text: "&Mouse Tracking Speed"
    }
    Label {
        x: Theme.dluX(6); y: Theme.dluY(16); width: implicitWidth; height: implicitHeight
        text: "Slow"
        color: trackingBar.enabled ? Theme.windowText : Theme.grayText
    }
    Label {
        x: Theme.dluX(98) - width; y: Theme.dluY(16); width: implicitWidth; height: implicitHeight
        text: "Fast"
        color: trackingBar.enabled ? Theme.windowText : Theme.grayText
    }
    SliderBar {
        id: trackingBar
        x: Theme.dluX(6); y: Theme.dluY(26); width: Theme.dluX(92); height: Theme.dluY(12)
        mnemonic: "m"
        enabled: inputSettings.ownsDevices
        minimum: 0
        maximum: 6
        value: Config.mouseTracking
        onScrolled: (action, position) => dialog.scrollTracking(action, position)
    }

    GroupBox {
        x: Theme.dluX(4); y: Theme.dluY(44); width: Theme.dluX(96); height: Theme.dluY(60)
        text: "&Double Click Speed"
    }
    Label { x: Theme.dluX(6); y: Theme.dluY(56); width: implicitWidth; height: implicitHeight; text: "Slow" }
    Label { x: Theme.dluX(98) - width; y: Theme.dluY(56); width: implicitWidth; height: implicitHeight; text: "Fast" }
    SliderBar {
        id: clickBar
        x: Theme.dluX(6); y: Theme.dluY(66); width: Theme.dluX(92); height: Theme.dluY(12)
        mnemonic: "d"
        minimum: dialog.clickMin
        maximum: dialog.clickMax
        value: dialog.clickMax + dialog.clickMin - Config.doubleClickSpeed
        onScrolled: (action, position) => dialog.scrollClick(action, position)
    }
    // Double-clicking here shows whether the speed suits: it changes colour.
    Rectangle {
        id: testPad
        x: Theme.dluX(31); y: Theme.dluY(80); width: Theme.dluX(36); height: Theme.dluY(16)
        color: dialog.testInverted ? Theme.windowText : Theme.window
        border.color: Theme.windowFrame
        border.width: 1

        Label {
            anchors.centerIn: parent
            width: implicitWidth
            height: implicitHeight
            text: "TEST"
            mnemonics: false
            color: dialog.testInverted ? Theme.window : Theme.windowText
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onDoubleClicked: dialog.testInverted = !dialog.testInverted
        }
    }

    // A picture of the mouse: the button being held shows dark.
    Rectangle {
        x: Theme.dluX(108); y: Theme.dluY(21); width: Theme.dluX(42); height: Theme.dluY(50)
        color: "transparent"
        border.color: Theme.windowFrame
        border.width: 1
    }
    Repeater {
        model: 2

        Rectangle {
            id: buttonPicture
            required property int index
            readonly property bool held: index === 0 ? inputSettings.leftDown : inputSettings.rightDown

            x: Theme.dluX(108) + index * (Theme.dluX(21) - 1)
            y: Theme.dluY(21)
            width: index === 0 ? Theme.dluX(21) : Theme.dluX(42) - Theme.dluX(21) + 1
            height: Theme.dluY(14)
            color: held ? Theme.windowText : Theme.window
            border.color: Theme.windowFrame
            border.width: 1

            Label {
                anchors.centerIn: parent
                width: implicitWidth
                height: implicitHeight
                text: (buttonPicture.index === 0) !== Config.swapMouseButtons ? "L" : "R"
                mnemonics: false
                color: buttonPicture.held ? Theme.window : Theme.windowText
            }
        }
    }

    CheckBox {
        id: swapBox
        x: Theme.dluX(104); y: Theme.dluY(78); width: implicitWidth; height: Theme.dluY(12)
        text: "&Swap Left/Right Buttons"
        enabled: inputSettings.ownsDevices
        checked: Config.swapMouseButtons
        onToggled: {
            Config.swapMouseButtons = checked
            checked = Qt.binding(function () { return Config.swapMouseButtons })
        }
    }
    CheckBox {
        id: trailsBox
        x: Theme.dluX(104); y: Theme.dluY(92); width: implicitWidth; height: Theme.dluY(12)
        text: "Mouse &Trails"
        checked: Config.mouseTrails
        onToggled: {
            Config.mouseTrails = checked
            checked = Qt.binding(function () { return Config.mouseTrails })
        }
    }

    // Not in the original, which knew no touch pads: a tap counts as a click.
    CheckBox {
        id: tapBox
        x: Theme.dluX(104); y: Theme.dluY(106); width: implicitWidth; height: Theme.dluY(12)
        text: "T&ap to Click"
        enabled: inputSettings.touchPad
        checked: Config.tapToClick
        onToggled: {
            Config.tapToClick = checked
            checked = Qt.binding(function () { return Config.tapToClick })
        }
    }

    PushButton {
        id: okButton
        x: Theme.dluX(160); y: Theme.dluY(4); width: Theme.dluX(36); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(160); y: Theme.dluY(20); width: Theme.dluX(36); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(160); y: Theme.dluY(40); width: Theme.dluX(36); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
