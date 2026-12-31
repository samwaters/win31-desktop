import QtQuick
import Win31DE

// The Setup button of the Desktop dialog: the options of the screen saver
// chosen there. Blank Screen and Mystify have none.
DialogWindow {
    id: dialog

    property string saver: ""
    readonly property bool stars: saver === "Starfield Simulation"
    readonly property string section: "Screen Saver." + (stars ? "Stars" : "Marquee")
    property int speed: 5

    function show(name) {
        saver = name
        if (name !== "Starfield Simulation" && name !== "Marquee") {
            messageBox.ask(name, "This screen saver has no options that you can set.", ["OK"], null)
            return
        }
        speed = Math.max(1, Math.min(10, settings.number(section, stars ? "WarpSpeed" : "Speed", 5)))
        densityField.text = String(Math.max(10, Math.min(200, settings.number("Screen Saver.Stars", "Density", 25))))
        textField.text = settings.text("Screen Saver.Marquee", "Text", "Win31DE")
        open()
    }
    function scroll(action, position) {
        var value = speed
        if (action === "lineLeft") value -= 1
        else if (action === "lineRight") value += 1
        else if (action === "pageLeft") value -= 3
        else if (action === "pageRight") value += 3
        else if (action === "thumb") value = position
        else if (action === "top") value = 1
        else if (action === "bottom") value = 10
        speed = Math.max(1, Math.min(10, value))
    }
    function stepDensity(direction, page) {
        var value = /^\d+$/.test(densityField.text) ? parseInt(densityField.text, 10) : 25
        densityField.text = String(Math.max(10, Math.min(200, value + direction * (page ? 5 : 1))))
        densityField.forceActiveFocus()
    }

    title: saver + " Setup"
    clientWidth: Theme.dluX(180)
    clientHeight: Theme.dluY(70)
    focusChain: [textField, speedBar, densityField, okButton, cancelButton]
    onAccepted: {
        if (stars) {
            var density = /^\d+$/.test(densityField.text) ? parseInt(densityField.text, 10) : -1
            if (density < 10 || density > 200) {
                messageBox.ask(dialog.title, "Specify a value for the Starfield Density between 10 and 200.",
                               ["OK"], function () {
                    densityField.forceActiveFocus()
                    densityField.selectAll()
                })
                return
            }
            settings.store(section, "WarpSpeed", speed)
            settings.store(section, "Density", density)
        } else {
            settings.store(section, "Speed", speed)
            settings.store(section, "Text", textField.text)
        }
        close()
    }
    onRejected: close()

    MessageDialog { id: messageBox }

    Label {
        visible: !dialog.stars
        x: Theme.dluX(6); y: Theme.dluY(8); width: implicitWidth; height: implicitHeight
        text: "&Text:"
    }
    EditField {
        id: textField
        visible: !dialog.stars
        x: Theme.dluX(30); y: Theme.dluY(6); width: Theme.dluX(96); height: Theme.dluY(12)
        mnemonic: "t"
        maximumLength: 80
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(dialog.stars ? 4 : 24); width: Theme.dluX(120); height: Theme.dluY(36)
        text: dialog.stars ? "&Warp Speed" : "&Speed"
    }
    Label {
        x: Theme.dluX(10); y: Theme.dluY(dialog.stars ? 15 : 35); width: implicitWidth; height: implicitHeight
        text: "Slow"
    }
    Label {
        x: Theme.dluX(122) - width; y: Theme.dluY(dialog.stars ? 15 : 35); width: implicitWidth; height: implicitHeight
        text: "Fast"
    }
    SliderBar {
        id: speedBar
        x: Theme.dluX(10); y: Theme.dluY(dialog.stars ? 25 : 45); width: Theme.dluX(112); height: Theme.dluY(10)
        mnemonic: dialog.stars ? "w" : "s"
        minimum: 1
        maximum: 10
        value: dialog.speed
        onScrolled: (action, position) => dialog.scroll(action, position)
    }

    Label {
        visible: dialog.stars
        x: Theme.dluX(6); y: Theme.dluY(50); width: implicitWidth; height: implicitHeight
        text: "Starfield &Density:"
    }
    EditField {
        id: densityField
        visible: dialog.stars
        x: Theme.dluX(76); y: Theme.dluY(48); width: Theme.dluX(24); height: Theme.dluY(12)
        mnemonic: "d"
        maximumLength: 3
    }
    SpinArrow {
        visible: dialog.stars
        x: Theme.dluX(100); y: Theme.dluY(48); width: Theme.dluX(7); height: Theme.dluY(12)
        onStepped: (direction, page) => dialog.stepDensity(direction, page)
        onFinished: densityField.selectAll()
    }

    PushButton {
        id: okButton
        x: Theme.dluX(134); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(134); y: Theme.dluY(23); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
}
