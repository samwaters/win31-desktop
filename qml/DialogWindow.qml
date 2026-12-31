import QtQuick
import QtQuick.Window

// Modal dialog box: dialog frame centred over the desktop, with a blocker
// behind it. `focusChain` lists the controls Tab cycles through; controls
// exposing a `mnemonic` respond to Alt+letter.
FocusScope {
    id: dialog

    property string title: ""
    property int clientWidth: 300
    property int clientHeight: 100
    property var focusChain: []
    property Item initialFocus: null
    default property alias content: frame.content
    readonly property bool isOpen: visible
    // True while a push button has the focus: it then acts as the default.
    readonly property bool buttonFocused: {
        var item = dialog.Window.activeFocusItem
        return visible && item !== null && item.isPushButton === true
    }
    property Item previousFocus: null
    // Message boxes take a mnemonic without Alt being held.
    property bool plainMnemonics: false
    // A modeless box leaves the dialog under it usable.
    property bool modeless: false
    // Where the box opens, when it is not to be centred.
    property point place: Qt.point(-1, -1)
    readonly property alias frameItem: frame
    signal opened()
    signal closed()
    signal accepted()
    signal rejected()

    function open() {
        frame.x = place.x >= 0 ? place.x : Math.max(0, Math.round((width - frame.width) / 2))
        frame.y = place.y >= 0 ? place.y : Math.max(0, Math.round((height - frame.height) / 3))
        previousFocus = dialog.Window.activeFocusItem
        WindowManager.modalCount += 1
        z = 200 + WindowManager.modalCount
        visible = true
        forceActiveFocus()
        var first = initialFocus ? initialFocus : nextFocusable(-1, 1)
        if (first)
            first.forceActiveFocus()
        opened()
    }
    function close() {
        if (!visible)
            return
        visible = false
        WindowManager.modalCount -= 1
        // Back to the dialog underneath, or to the active window.
        if (WindowManager.modalCount > 0 && previousFocus)
            previousFocus.forceActiveFocus()
        else
            WindowManager.refocus()
        previousFocus = null
        closed()
    }
    function nextFocusable(from, direction) {
        for (var step = 1; step <= focusChain.length; ++step) {
            var index = (from + direction * step + focusChain.length * 2) % focusChain.length
            var item = focusChain[index]
            if (item && item.enabled && item.visible)
                return item
        }
        return null
    }
    function focusIndex() {
        for (var i = 0; i < focusChain.length; ++i) {
            if (focusChain[i] && focusChain[i].activeFocus)
                return i
        }
        return -1
    }
    // Moves to the control with this mnemonic and, for buttons, presses it.
    // Returns whether a control had it.
    function activateMnemonic(letter) {
        for (var i = 0; i < focusChain.length; ++i) {
            var item = focusChain[i]
            if (item && item.enabled && item.visible && item.mnemonic === letter) {
                item.forceActiveFocus()
                if (typeof item.clicked === "function")
                    item.clicked()
                return true
            }
        }
        return false
    }
    // As in the original, a letter needs no Alt while the focus is on a
    // button or box, which has no use for typed text itself.
    function focusTakesText() {
        var index = focusIndex()
        return index >= 0 && typeof focusChain[index].clicked !== "function"
    }
    function moveFocus(direction) {
        var target = nextFocusable(focusIndex(), direction)
        if (target)
            target.forceActiveFocus()
    }

    parent: WindowManager.overlay
    anchors.fill: parent
    visible: false
    z: 200

    MouseArea {
        anchors.fill: parent
        enabled: !dialog.modeless
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: (wheel) => { wheel.accepted = true }
    }

    WindowFrame {
        id: frame
        frameStyle: "dialog"
        title: dialog.title
        width: dialog.clientWidth + leftInset + rightInset
        height: dialog.clientHeight + topInset + bottomInset
        onCloseRequested: dialog.rejected()
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) {
            dialog.rejected()
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            dialog.accepted()
        } else if (event.key === Qt.Key_Tab) {
            dialog.moveFocus(1)
        } else if (event.key === Qt.Key_Backtab) {
            dialog.moveFocus(-1)
        } else if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z
                   && ((event.modifiers & Qt.AltModifier) || plainMnemonics || !focusTakesText())) {
            if (!activateMnemonic(String.fromCharCode(event.key).toLowerCase()))
                return
        } else {
            return
        }
        event.accepted = true
    }
}
