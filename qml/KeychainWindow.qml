import QtQuick
import QtQuick.Window
import Win31DE

// Keychain: the passwords saved in the user's password store, which is
// GNOME Keyring or KDE Wallet, whichever was picked the first time this
// window was opened. It starts as an icon and goes back to one when closed.
// The work is done by `keychain` (see src/keychain.h); the store keeps the
// passwords, and other programs save theirs in it too.
DesktopWindow {
    id: window

    readonly property int clientWidth: Theme.dluX(300)
    readonly property int clientHeight: Theme.dluY(196)
    readonly property int buttonLeft: Theme.dluX(240)
    readonly property int buttonWidth: Theme.dluX(54)
    readonly property int listWidth: Theme.dluX(228)
    readonly property var columns: [Theme.dluX(150)]
    readonly property var focusChain: [itemList, showButton, newButton, editButton, deleteButton, closeButton,
                                       lockButton, passwordButton, storeButton]
    readonly property Item focusItem: window.Window.activeFocusItem
    property Item lastFocus: null
    property string selectedPath: ""
    // The password on show, and whose it is. It goes when anything else is
    // selected, when the keychain is locked and when the window is put away.
    property string shownPath: ""
    property string shownPassword: ""
    // Set while a dialog of this window is waiting for the result of what
    // it asked for: "unlock", "create" or "change".
    property string asking: ""
    // Whether the window has asked for the password since it was opened.
    property bool offered: false
    // The notice that has been shown, so that it is shown once.
    property string toldNotice: ""

    readonly property bool open: keychain.state === "open"
    readonly property var rows: keychain.items.map(function (item) { return item.name + "\t" + item.changed })
    readonly property var selected: open && itemList.currentIndex >= 0 && itemList.currentIndex < keychain.items.length
                                    ? keychain.items[itemList.currentIndex] : null
    readonly property string statusText: {
        if (keychain.state === "unchosen")
            return "No store chosen"
        if (keychain.state === "starting")
            return "Starting..."
        if (keychain.state === "missing")
            return keychain.problem
        if (keychain.state === "empty")
            return "No keychain yet"
        if (keychain.state === "locked")
            return "Locked"
        return keychain.items.length === 1 ? "Unlocked, 1 password" : "Unlocked, " + keychain.items.length + " passwords"
    }

    function hidePassword() {
        shownPath = ""
        shownPassword = ""
    }
    // Keeps the same password selected when the list changes under it.
    function resync() {
        var index = -1
        for (var i = 0; i < keychain.items.length; ++i) {
            if (keychain.items[i].path === selectedPath)
                index = i
        }
        itemList.currentIndex = index >= 0 ? index : (keychain.items.length > 0 ? 0 : -1)
        selectedPath = itemList.currentIndex >= 0 ? keychain.items[itemList.currentIndex].path : ""
        if (shownPath !== selectedPath || !open)
            hidePassword()
    }
    function report(message) {
        messageBox.ask("Keychain", message, ["OK"], null)
    }

    function chooseStore() {
        storeDialog.show(keychain.provider, function (choice) {
            window.offered = false
            keychain.choose(choice)
        })
    }
    // Asks for whatever the keychain needs before it can be used: a store,
    // a first password, or the password that unlocks it.
    function offer() {
        if (minimized || WindowManager.modalCount > 0 || keychain.busy || asking !== "")
            return
        if (keychain.state === "unchosen") {
            offered = true
            chooseStore()
        } else if (keychain.state === "empty" && keychain.ownPrompts) {
            offered = true
            askPassword("create")
        } else if (keychain.state === "locked") {
            offered = true
            unlock()
        }
    }
    function askPassword(mode) {
        passwordDialog.show(mode, keychain.storeName, function (first, second) {
            window.asking = mode
            if (mode === "create")
                keychain.create(second)
            else if (mode === "change")
                keychain.changePassword(first, second)
            else
                keychain.unlock(first)
        })
    }
    function unlock() {
        if (keychain.ownPrompts)
            askPassword("unlock")
        else
            keychain.unlockWithStore()
    }
    function toggleLock() {
        if (keychain.busy)
            return
        hidePassword()
        if (keychain.state === "locked")
            unlock()
        else if (keychain.state === "empty")
            keychain.ownPrompts ? askPassword("create") : keychain.create("-")
        else if (open)
            keychain.lock()
    }
    function changeKeychainPassword() {
        // KDE Wallet asks for the old and the new password in its own box.
        if (keychain.running === "kde")
            keychain.changePassword("", "")
        else
            askPassword("change")
    }
    function toggleShow() {
        if (!selected || keychain.busy)
            return
        if (shownPath === selected.path)
            hidePassword()
        else
            keychain.reveal(selected.path)
    }
    function newItem() {
        itemDialog.show(null, function (entry) {
            keychain.add(entry.name, entry.user, entry.usedFor, entry.password)
        })
    }
    function editItem() {
        var item = selected
        if (!item)
            return
        itemDialog.show(item, function (entry) {
            window.hidePassword()
            keychain.change(item.path, entry.name, entry.password)
        })
    }
    function deleteItem() {
        var item = selected
        if (!item)
            return
        messageBox.ask("Keychain", "Are you sure you want to delete the password \"" + item.name + "\"?\n\n"
                       + "Programs that saved it will ask for it again.", ["&Yes", "&No"], function (choice) {
            if (choice === 0) {
                window.hidePassword()
                keychain.remove(item.path)
            }
        })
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
            if (focusChain[i].activeFocus)
                return i
        }
        return -1
    }
    function activateMnemonic(letter) {
        for (var i = 0; i < focusChain.length; ++i) {
            var item = focusChain[i]
            if (item.enabled && item.visible && item.mnemonic === letter) {
                item.forceActiveFocus()
                if (item.isPushButton === true)
                    item.clicked()
                return true
            }
        }
        return false
    }

    function takeFocus() {
        var target = lastFocus && lastFocus.visible && lastFocus.enabled ? lastFocus : nextFocusable(-1, 1)
        if (target)
            target.forceActiveFocus()
        else
            forceActiveFocus()
        if (WindowManager.seat)
            desktopServices.releaseKeyboard(WindowManager.seat)
    }
    // The window has one size; Cascade and Tile only move it.
    function applyGeometry(left, top, newWidth, newHeight) {
        x = left
        y = top
    }
    function requestClose() { WindowManager.minimize(window) }

    title: "Keychain"
    iconKind: "keychain"
    frameStyle: "border"
    maxBox: false
    minimized: true
    x: 150
    y: 60
    width: clientWidth + leftInset + rightInset
    height: clientHeight + topInset + bottomInset

    onFocusItemChanged: {
        var index = focusIndex()
        if (index >= 0)
            lastFocus = focusChain[index]
    }
    onMinimizedChanged: {
        hidePassword()
        offered = false
        if (!minimized)
            Qt.callLater(offer)
    }
    Component.onCompleted: {
        if (WindowManager.desktop && WindowManager.desktop.height > 0)
            iconPosition = WindowManager.parkPosition(window)
        // Every new window comes to the front; this one starts out of the way.
        if (WindowManager.activeWindow === window)
            Qt.callLater(WindowManager.activateTopmost)
    }

    Binding { target: keychain; property: "watching"; value: !window.minimized }
    Connections {
        target: keychain
        function onChanged() {
            window.resync()
            if (keychain.notice !== window.toldNotice && !window.minimized && WindowManager.modalCount === 0) {
                window.toldNotice = keychain.notice
                if (keychain.notice !== "")
                    window.report(keychain.notice)
            }
            if (!window.offered)
                Qt.callLater(window.offer)
        }
        function onBusyChanged() { WindowManager.busy = keychain.busy }
        function onSecretRead(path, password) {
            if (window.selected && window.selected.path === path && !window.minimized) {
                window.shownPath = path
                window.shownPassword = password
            }
        }
        function onActionFinished(ok, message, wrongPassword) {
            var asked = window.asking
            window.asking = ""
            if (ok)
                return
            if (wrongPassword && asked !== "") {
                messageBox.ask("Keychain", message, ["OK"], function () { window.askPassword(asked) })
            } else if (message !== "") {
                window.report(message)
            }
        }
    }
    // Programs add and change passwords without the store always saying so.
    Timer {
        interval: 5000
        repeat: true
        running: !window.minimized && keychain.state !== "unchosen"
        onTriggered: keychain.refresh()
    }

    Label { x: Theme.dluX(6); y: Theme.dluY(4); width: implicitWidth; height: implicitHeight; text: "Saved &Passwords:" }
    Label {
        x: Theme.dluX(6) + 3 + window.columns[0]; y: Theme.dluY(4)
        width: implicitWidth; height: implicitHeight
        bold: false
        mnemonics: false
        text: "Changed"
    }
    ListBox {
        id: itemList
        x: Theme.dluX(6); y: Theme.dluY(14); width: window.listWidth; height: Theme.dluY(84)
        mnemonic: "p"
        model: window.rows
        tabStops: window.columns
        enabled: window.open
        onSelected: (index) => {
            window.selectedPath = keychain.items[index].path
            if (window.shownPath !== window.selectedPath)
                window.hidePassword()
        }
        onActivated: window.toggleShow()
    }
    PushButton {
        id: showButton
        x: window.buttonLeft; y: Theme.dluY(14); width: window.buttonWidth; height: Theme.dluY(14)
        text: window.selected && window.shownPath === window.selected.path ? "&Hide" : "&Show"
        enabled: window.selected !== null && !keychain.busy
        onClicked: window.toggleShow()
    }
    PushButton {
        id: newButton
        x: window.buttonLeft; y: Theme.dluY(31); width: window.buttonWidth; height: Theme.dluY(14)
        text: "&New..."
        enabled: window.open && !keychain.busy
        onClicked: window.newItem()
    }
    PushButton {
        id: editButton
        x: window.buttonLeft; y: Theme.dluY(48); width: window.buttonWidth; height: Theme.dluY(14)
        text: "&Edit..."
        enabled: window.selected !== null && !keychain.busy
        onClicked: window.editItem()
    }
    PushButton {
        id: deleteButton
        x: window.buttonLeft; y: Theme.dluY(65); width: window.buttonWidth; height: Theme.dluY(14)
        text: "&Delete"
        enabled: window.selected !== null && !keychain.busy
        onClicked: window.deleteItem()
    }
    PushButton {
        id: closeButton
        x: window.buttonLeft; y: Theme.dluY(84); width: window.buttonWidth; height: Theme.dluY(14)
        text: "Close"
        onClicked: window.requestClose()
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(102); width: Theme.dluX(288); height: Theme.dluY(50)
        text: "Selected Password"
    }
    Label {
        x: Theme.dluX(12); y: Theme.dluY(114); width: Theme.dluX(276); height: implicitHeight
        visible: window.selected === null
        bold: false
        mnemonics: false
        text: window.open ? "There are no saved passwords." : ""
    }
    Repeater {
        model: window.selected === null ? [] : [
            { name: "Name:", value: window.selected.name },
            { name: "Details:", value: window.selected.details !== "" ? window.selected.details : "None" },
            { name: "Password:", value: window.shownPath === window.selected.path ? window.shownPassword
                                                                                    : "********" },
            { name: "Saved:", value: window.selected.created }
        ]
        Item {
            id: line
            required property int index
            required property var modelData
            x: Theme.dluX(12); y: Theme.dluY(113 + 9 * index)
            width: Theme.dluX(276); height: caption.height
            clip: true

            Label {
                id: caption
                width: implicitWidth; height: implicitHeight
                bold: false
                mnemonics: false
                text: line.modelData.name
            }
            Label {
                x: Theme.dluX(42)
                width: implicitWidth; height: implicitHeight
                bold: false
                mnemonics: false
                text: line.modelData.value
            }
        }
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(156); width: Theme.dluX(288); height: Theme.dluY(34)
        text: "Keychain"
    }
    Repeater {
        model: [
            { name: "Store:", value: keychain.storeName !== "" ? keychain.storeName : "None" },
            { name: "Status:", value: window.statusText }
        ]
        Item {
            id: fact
            required property int index
            required property var modelData
            x: Theme.dluX(12); y: Theme.dluY(167 + 9 * index)
            width: Theme.dluX(122); height: factCaption.height
            clip: true

            Label {
                id: factCaption
                width: implicitWidth; height: implicitHeight
                bold: false
                mnemonics: false
                text: fact.modelData.name
            }
            Label {
                x: Theme.dluX(28)
                width: implicitWidth; height: implicitHeight
                bold: false
                mnemonics: false
                text: fact.modelData.value
            }
        }
    }
    PushButton {
        id: lockButton
        x: Theme.dluX(138); y: Theme.dluY(169); width: Theme.dluX(40); height: Theme.dluY(14)
        text: keychain.state === "locked" ? "&Unlock..." : keychain.state === "empty" ? "&Create..." : "&Lock"
        enabled: !keychain.busy && (window.open || keychain.state === "locked" || keychain.state === "empty")
        onClicked: window.toggleLock()
    }
    PushButton {
        id: passwordButton
        x: Theme.dluX(182); y: Theme.dluY(169); width: Theme.dluX(62); height: Theme.dluY(14)
        text: "Change &Key..."
        enabled: window.open && keychain.ownPrompts && !keychain.busy
        onClicked: window.changeKeychainPassword()
    }
    PushButton {
        id: storeButton
        x: Theme.dluX(248); y: Theme.dluY(169); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "S&tore..."
        enabled: !keychain.busy
        onClicked: window.chooseStore()
    }

    KeychainStoreDialog { id: storeDialog }
    KeychainPasswordDialog { id: passwordDialog }
    KeychainItemDialog { id: itemDialog }
    MessageDialog { id: messageBox }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Tab) {
            var next = nextFocusable(focusIndex(), 1)
            if (next)
                next.forceActiveFocus()
        } else if (event.key === Qt.Key_Backtab) {
            var previous = nextFocusable(focusIndex(), -1)
            if (previous)
                previous.forceActiveFocus()
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            var index = focusIndex()
            if (index < 0)
                return
            var item = focusChain[index]
            if (item === itemList)
                toggleShow()
            else if (typeof item.clicked === "function")
                item.clicked()
        } else if (event.key === Qt.Key_Space && focusIndex() >= 0 && focusChain[focusIndex()].isPushButton === true) {
            focusChain[focusIndex()].clicked()
        } else if (event.key === Qt.Key_Delete && focusIndex() === 0) {
            deleteItem()
        } else if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z) {
            if (!activateMnemonic(String.fromCharCode(event.key).toLowerCase()))
                return
        } else {
            return
        }
        event.accepted = true
    }
}
