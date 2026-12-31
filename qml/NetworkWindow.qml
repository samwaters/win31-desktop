import QtQuick
import QtQuick.Window
import Win31DE

// Network: what the machine is connected to, the saved connections, and, when
// there is a wireless card, the networks in range. It starts as an icon and
// goes back to one when closed. The work is done by `network` (see
// src/network.h), which talks to NetworkManager.
DesktopWindow {
    id: window

    readonly property var connected: network.devices.filter(function (device) { return device.connected })
    readonly property var primary: connected.length > 0 ? connected[0] : null
    readonly property bool showWifi: network.wifiPresent
    readonly property int clientWidth: Theme.dluX(250)
    readonly property int clientHeight: Theme.dluY(showWifi ? 204 : 114)
    readonly property int buttonLeft: Theme.dluX(198)
    readonly property int buttonWidth: Theme.dluX(46)
    readonly property int listWidth: Theme.dluX(186)
    readonly property var focusChain: [connectionList, connectButton, closeButton,
                                       wifiCheck, networkList, joinButton, hiddenButton, rescanButton]
    readonly property Item focusItem: window.Window.activeFocusItem
    property Item lastFocus: null
    property string selectedUuid: ""
    property string selectedSsid: ""
    property var pending: null       // what the action in progress is for
    property string busyText: ""

    readonly property string statusText: {
        if (!network.available)
            return network.problem !== "" ? network.problem : "Looking for NetworkManager..."
        if (network.busy && busyText !== "")
            return busyText
        if (primary) {
            var text = "Connected to " + primary.connection
            if (connected.length === 2)
                text += " and 1 other"
            else if (connected.length > 2)
                text += " and " + (connected.length - 1) + " others"
            if (network.connectivity === "limited")
                text += " (no Internet access)"
            else if (network.connectivity === "portal")
                text += " (sign-in needed)"
            return text
        }
        return network.state.indexOf("connecting") === 0 ? "Connecting..." : "Not connected"
    }
    readonly property string deviceText: {
        if (!primary)
            return ""
        var text = primary.device + " (" + primary.typeName
        if (primary.type === "wifi") {
            for (var i = 0; i < network.wifiNetworks.length; ++i) {
                if (network.wifiNetworks[i].inUse)
                    text += ", signal " + network.wifiNetworks[i].signal + "%"
            }
        }
        return text + ")"
    }
    readonly property var connectionRows: network.connections.map(function (entry) {
        return entry.name + "\t" + entry.typeName + "\t" + entry.status
    })
    readonly property var networkRows: network.wifiNetworks.map(function (entry) {
        return entry.ssid + "\t" + entry.signal + "%\t" + securityName(entry) + "\t" + (entry.inUse ? "Connected" : "")
    })
    readonly property var selectedConnection: connectionList.currentIndex >= 0
                                              && connectionList.currentIndex < network.connections.length
                                              ? network.connections[connectionList.currentIndex] : null
    readonly property var selectedNetwork: networkList.currentIndex >= 0
                                           && networkList.currentIndex < network.wifiNetworks.length
                                           ? network.wifiNetworks[networkList.currentIndex] : null

    function securityName(entry) {
        if (entry.kind === "open")
            return "Open"
        if (entry.kind === "enterprise")
            return "Enterprise"
        return entry.security.replace("WPA1", "WPA").replace(/ /g, "/")
    }
    // Keeps the same connection and network selected when the lists change
    // under them.
    function resync() {
        var index = -1
        for (var i = 0; i < network.connections.length; ++i) {
            if (network.connections[i].uuid === selectedUuid)
                index = i
        }
        connectionList.currentIndex = index >= 0 ? index : (network.connections.length > 0 ? 0 : -1)
        selectedUuid = connectionList.currentIndex >= 0 ? network.connections[connectionList.currentIndex].uuid : ""
        index = -1
        for (var j = 0; j < network.wifiNetworks.length; ++j) {
            if (network.wifiNetworks[j].ssid === selectedSsid)
                index = j
        }
        networkList.currentIndex = index >= 0 ? index : (network.wifiNetworks.length > 0 ? 0 : -1)
        selectedSsid = networkList.currentIndex >= 0 ? network.wifiNetworks[networkList.currentIndex].ssid : ""
    }
    function report(message) {
        messageBox.ask("Network", message, ["OK"], null)
    }
    // The saved connection the wireless card is using, if any.
    function activeWifiUuid() {
        for (var i = 0; i < network.connections.length; ++i) {
            var entry = network.connections[i]
            if (entry.active && entry.type === "802-11-wireless")
                return entry.uuid
        }
        return ""
    }

    function toggleConnection() {
        var entry = selectedConnection
        if (!entry || network.busy)
            return
        if (entry.active) {
            pending = { name: entry.name }
            busyText = "Disconnecting from " + entry.name + "..."
            network.disconnectProfile(entry.uuid)
        } else {
            pending = { name: entry.name, uuid: entry.uuid, wireless: entry.type === "802-11-wireless" }
            busyText = "Connecting to " + entry.name + "..."
            network.connectProfile(entry.uuid, "")
        }
    }
    function joinNetwork() {
        var entry = selectedNetwork
        if (!entry || network.busy)
            return
        if (entry.inUse) {
            var uuid = entry.uuid !== "" ? entry.uuid : activeWifiUuid()
            if (uuid === "")
                return
            pending = { name: entry.ssid }
            busyText = "Disconnecting from " + entry.ssid + "..."
            network.disconnectProfile(uuid)
        } else if (entry.uuid !== "") {
            pending = { name: entry.ssid, uuid: entry.uuid, wireless: true }
            busyText = "Connecting to " + entry.ssid + "..."
            network.connectProfile(entry.uuid, "")
        } else if (entry.kind === "enterprise") {
            report("\"" + entry.ssid + "\" asks for a user name as well as a password (802.1X), "
                   + "which Network cannot set up.")
        } else if (entry.kind === "open" || entry.kind === "owe") {
            join(entry.ssid, entry.kind, "", false)
        } else {
            passwordDialog.show(entry.ssid, function (password) { join(entry.ssid, entry.kind, password, false) })
        }
    }
    function join(ssid, kind, password, hidden) {
        pending = { name: ssid }
        busyText = "Connecting to " + ssid + "..."
        network.connectNetwork(ssid, kind, password, hidden)
    }
    function actionFinished(ok, message, needsPassword) {
        var what = pending
        pending = null
        busyText = ""
        if (ok || !what)
            return
        if (needsPassword && what.wireless && !what.asked) {
            // The saved connection has no password, or an old one.
            passwordDialog.show(what.name, function (password) {
                pending = { name: what.name, uuid: what.uuid, wireless: true, asked: true }
                busyText = "Connecting to " + what.name + "..."
                network.connectProfile(what.uuid, password)
            })
        } else if (needsPassword) {
            report("Could not connect to \"" + what.name + "\". The password was not accepted.")
        } else {
            report("Could not complete the request for \"" + what.name + "\".\n\n" + message)
        }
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
                if (typeof item.clicked === "function" && item.isPushButton === true || item === wifiCheck)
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

    title: "Network"
    iconKind: "network"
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
        if (!minimized)
            network.refresh(false)
    }
    Component.onCompleted: {
        if (WindowManager.desktop && WindowManager.desktop.height > 0)
            iconPosition = WindowManager.parkPosition(window)
        // Every new window comes to the front; this one starts out of the way.
        if (WindowManager.activeWindow === window)
            Qt.callLater(WindowManager.activateTopmost)
        network.refresh(false)
    }

    Connections {
        target: network
        function onChanged() { window.resync() }
        function onActionFinished(ok, message, needsPassword) { window.actionFinished(ok, message, needsPassword) }
        function onBusyChanged() { WindowManager.busy = network.busy }
    }
    // Only looks while there is someone to see it.
    Timer {
        interval: 5000
        repeat: true
        running: !window.minimized
        onTriggered: network.refresh(false)
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(3); width: Theme.dluX(238); height: Theme.dluY(47)
        text: "Status"
    }
    Label {
        x: Theme.dluX(12); y: Theme.dluY(14); width: Theme.dluX(226); height: implicitHeight
        mnemonics: false
        text: window.statusText
    }
    Label {
        x: Theme.dluX(12); y: Theme.dluY(25); width: implicitWidth; height: implicitHeight
        visible: window.primary !== null
        bold: false
        text: "Device:"
    }
    Label {
        x: Theme.dluX(46); y: Theme.dluY(25); width: implicitWidth; height: implicitHeight
        visible: window.primary !== null
        bold: false
        mnemonics: false
        text: window.deviceText
    }
    Label {
        x: Theme.dluX(12); y: Theme.dluY(36); width: implicitWidth; height: implicitHeight
        visible: window.primary !== null
        bold: false
        text: "Address:"
    }
    Label {
        x: Theme.dluX(46); y: Theme.dluY(36); width: implicitWidth; height: implicitHeight
        visible: window.primary !== null
        bold: false
        mnemonics: false
        text: window.primary && window.primary.address !== "" ? window.primary.address : "None"
    }
    Label {
        x: Theme.dluX(126); y: Theme.dluY(36); width: implicitWidth; height: implicitHeight
        visible: window.primary !== null && window.primary.gateway !== ""
        bold: false
        text: "Gateway:"
    }
    Label {
        x: Theme.dluX(162); y: Theme.dluY(36); width: implicitWidth; height: implicitHeight
        visible: window.primary !== null && window.primary.gateway !== ""
        bold: false
        mnemonics: false
        text: window.primary ? window.primary.gateway : ""
    }

    Label { x: Theme.dluX(6); y: Theme.dluY(55); width: implicitWidth; height: implicitHeight; text: "&Connections:" }
    ListBox {
        id: connectionList
        x: Theme.dluX(6); y: Theme.dluY(65); width: window.listWidth; height: Theme.dluY(44)
        mnemonic: "c"
        model: window.connectionRows
        tabStops: [Theme.dluX(98), Theme.dluX(136)]
        onSelected: (index) => window.selectedUuid = network.connections[index].uuid
        onActivated: window.toggleConnection()
    }
    PushButton {
        id: connectButton
        x: window.buttonLeft; y: Theme.dluY(65); width: window.buttonWidth; height: Theme.dluY(14)
        text: window.selectedConnection && window.selectedConnection.active ? "&Disconnect" : "C&onnect"
        enabled: network.available && !network.busy && window.selectedConnection !== null
        onClicked: window.toggleConnection()
    }
    PushButton {
        id: closeButton
        x: window.buttonLeft; y: Theme.dluY(82); width: window.buttonWidth; height: Theme.dluY(14)
        text: "Close"
        onClicked: window.requestClose()
    }

    CheckBox {
        id: wifiCheck
        x: Theme.dluX(6); y: Theme.dluY(114); width: Theme.dluX(100); height: Theme.dluY(12)
        visible: window.showWifi
        enabled: !network.busy
        text: "&Wireless enabled"
        checked: network.wifiEnabled
        onToggled: {
            window.pending = { name: "the wireless card" }
            window.busyText = checked ? "Turning wireless on..." : "Turning wireless off..."
            network.setWifiEnabled(checked)
            checked = Qt.binding(function () { return network.wifiEnabled })
        }
    }
    Label {
        x: Theme.dluX(6); y: Theme.dluY(129); width: implicitWidth; height: implicitHeight
        visible: window.showWifi
        text: "Wireless &networks:"
        color: network.wifiEnabled ? Theme.windowText : Theme.grayText
    }
    ListBox {
        id: networkList
        x: Theme.dluX(6); y: Theme.dluY(139); width: window.listWidth; height: Theme.dluY(60)
        visible: window.showWifi
        enabled: network.wifiEnabled
        mnemonic: "n"
        model: window.networkRows
        tabStops: [Theme.dluX(80), Theme.dluX(102), Theme.dluX(144)]
        onSelected: (index) => window.selectedSsid = network.wifiNetworks[index].ssid
        onActivated: window.joinNetwork()
    }
    PushButton {
        id: joinButton
        x: window.buttonLeft; y: Theme.dluY(139); width: window.buttonWidth; height: Theme.dluY(14)
        visible: window.showWifi
        text: window.selectedNetwork && window.selectedNetwork.inUse ? "Disconnec&t" : "Connec&t"
        enabled: network.wifiEnabled && !network.busy && window.selectedNetwork !== null
        onClicked: window.joinNetwork()
    }
    PushButton {
        id: hiddenButton
        x: window.buttonLeft; y: Theme.dluY(156); width: window.buttonWidth; height: Theme.dluY(14)
        visible: window.showWifi
        text: "&Hidden..."
        enabled: network.wifiEnabled && !network.busy
        onClicked: hiddenDialog.show(function (choice) {
            window.join(choice.ssid, choice.kind, choice.password, true)
        })
    }
    PushButton {
        id: rescanButton
        x: window.buttonLeft; y: Theme.dluY(173); width: window.buttonWidth; height: Theme.dluY(14)
        visible: window.showWifi
        text: "&Rescan"
        enabled: network.wifiEnabled && !network.busy
        onClicked: network.refresh(true)
    }

    NetworkPasswordDialog { id: passwordDialog }
    HiddenNetworkDialog { id: hiddenDialog }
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
            if (item === connectionList)
                toggleConnection()
            else if (item === networkList)
                joinNetwork()
            else if (typeof item.clicked === "function")
                item.clicked()
        } else if (event.key === Qt.Key_Space && focusIndex() >= 0 && focusChain[focusIndex()].isPushButton === true) {
            focusChain[focusIndex()].clicked()
        } else if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z) {
            if (!activateMnemonic(String.fromCharCode(event.key).toLowerCase()))
                return
        } else {
            return
        }
        event.accepted = true
    }
}
