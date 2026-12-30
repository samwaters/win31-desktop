import QtQuick

// Message box in the System font. `ask` shows it and calls `callback` with
// the index of the button the user chose (-1 if dismissed).
DialogWindow {
    id: box

    property string message: ""
    property var buttons: ["OK"]
    property var callback: null
    plainMnemonics: true

    function ask(titleText, messageText, buttonLabels, onChoice) {
        if (isOpen)
            close()
        title = titleText
        message = messageText
        buttons = buttonLabels && buttonLabels.length > 0 ? buttonLabels : ["OK"]
        callback = onChoice ? onChoice : null
        open()
    }
    function choose(index) {
        var handler = callback
        callback = null
        close()
        if (handler)
            handler(index)
    }

    readonly property int buttonWidth: 8 * Theme.systemCharWidth + 16
    readonly property int buttonGap: 2 * Theme.systemCharWidth
    readonly property int buttonsWidth: buttons.length * buttonWidth + (buttons.length - 1) * buttonGap

    clientWidth: Math.max(text.width + 4 * Theme.systemCharWidth, buttonsWidth + 4 * Theme.systemCharWidth)
    clientHeight: text.height + Theme.systemCharHeight * 3 + 26
    focusChain: {
        var chain = []
        for (var i = 0; i < buttonRepeater.count; ++i)
            chain.push(buttonRepeater.itemAt(i))
        return chain
    }
    onAccepted: {
        var focused = focusIndex()
        choose(focused >= 0 ? focused : 0)
    }
    onRejected: choose(buttons.length > 1 ? buttons.length - 1 : 0)

    Label {
        id: text
        x: Math.round((box.clientWidth - width) / 2)
        y: Theme.systemCharHeight
        width: Math.min(implicitWidth, 420)
        height: implicitHeight
        wrapWidth: probe.implicitWidth > 420 ? 420 : 0
        text: box.message
        font: Theme.systemFont
        bold: false
        mnemonics: false
    }
    Label {
        id: probe
        visible: false
        text: box.message
        font: Theme.systemFont
        bold: false
        mnemonics: false
    }

    Row {
        x: Math.round((box.clientWidth - box.buttonsWidth) / 2)
        y: box.clientHeight - Theme.systemCharHeight - height + 2
        spacing: box.buttonGap

        Repeater {
            id: buttonRepeater
            model: box.buttons

            PushButton {
                required property int index
                required property var modelData
                width: box.buttonWidth
                height: Theme.systemCharHeight + 12
                text: modelData
                systemStyle: true
                isDefault: index === 0 && !box.buttonFocused
                onClicked: box.choose(index)
            }
        }
    }
}
