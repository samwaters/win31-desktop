import QtQuick
import QtQuick.Window
import Win31DE

// Drives: the removable drives that are plugged in (USB sticks and disks,
// memory cards, discs), with their size and, once mounted, how full they
// are. It starts as an icon and goes back to one when closed. A drive that
// is plugged in only appears in the list: nothing is mounted without being
// asked and nothing is announced. The work is done by `drives` (see
// src/drives.h), which talks to the system's disk service.
DesktopWindow {
    id: window

    readonly property int clientWidth: Theme.dluX(292)
    readonly property int clientHeight: Theme.dluY(136)
    readonly property int buttonLeft: Theme.dluX(240)
    readonly property int buttonWidth: Theme.dluX(46)
    readonly property int listWidth: Theme.dluX(228)
    // Where the columns of the list start.
    readonly property var columns: [Theme.dluX(76), Theme.dluX(108), Theme.dluX(140), Theme.dluX(172)]
    readonly property var focusChain: [driveList, mountButton, refreshButton, closeButton]
    readonly property Item focusItem: window.Window.activeFocusItem
    property Item lastFocus: null
    property string selectedPath: ""
    property string pendingName: ""

    readonly property var rows: drives.volumes.map(function (volume) {
        return volume.name + "\t" + drives.sizeText(volume.size) + "\t" + drives.sizeText(volume.used)
             + "\t" + drives.sizeText(volume.free) + "\t" + stateName(volume)
    })
    readonly property var selected: driveList.currentIndex >= 0 && driveList.currentIndex < drives.volumes.length
                                    ? drives.volumes[driveList.currentIndex] : null
    readonly property bool canToggle: selected !== null && !drives.busy
                                      && (selected.state === "mounted" || selected.state === "unmounted")

    function stateName(volume) {
        if (volume.state === "mounted")
            return volume.readOnly ? "Read-only" : "Mounted"
        if (volume.state === "encrypted")
            return "Encrypted"
        if (volume.state === "unformatted")
            return "Unformatted"
        return "Not mounted"
    }
    // Keeps the same drive selected when the list changes under it.
    function resync() {
        var index = -1
        for (var i = 0; i < drives.volumes.length; ++i) {
            if (drives.volumes[i].path === selectedPath)
                index = i
        }
        driveList.currentIndex = index >= 0 ? index : (drives.volumes.length > 0 ? 0 : -1)
        selectedPath = driveList.currentIndex >= 0 ? drives.volumes[driveList.currentIndex].path : ""
    }
    function toggleMount() {
        if (!canToggle)
            return
        pendingName = selected.name
        if (selected.state === "mounted")
            drives.unmount(selected.path)
        else
            drives.mount(selected.path)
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

    title: "Drives"
    iconKind: "drives"
    frameStyle: "border"
    maxBox: false
    minimized: true
    x: 110
    y: 90
    width: clientWidth + leftInset + rightInset
    height: clientHeight + topInset + bottomInset

    onFocusItemChanged: {
        var index = focusIndex()
        if (index >= 0)
            lastFocus = focusChain[index]
    }
    Component.onCompleted: {
        if (WindowManager.desktop && WindowManager.desktop.height > 0)
            iconPosition = WindowManager.parkPosition(window)
        // Every new window comes to the front; this one starts out of the way.
        if (WindowManager.activeWindow === window)
            Qt.callLater(WindowManager.activateTopmost)
    }

    Binding { target: drives; property: "watching"; value: !window.minimized }
    Connections {
        target: drives
        function onChanged() { window.resync() }
        function onBusyChanged() { WindowManager.busy = drives.busy }
        function onActionFinished(ok, message) {
            if (!ok)
                messageBox.ask("Drives", "Could not complete the request for \"" + window.pendingName + "\".\n\n"
                               + message, ["OK"], null)
        }
    }
    // How full a mounted drive is changes without the disk service saying so.
    Timer {
        interval: 5000
        repeat: true
        running: !window.minimized
        onTriggered: drives.refresh()
    }

    Label { x: Theme.dluX(6); y: Theme.dluY(4); width: implicitWidth; height: implicitHeight; text: "&Drives:" }
    Repeater {
        model: ["Size", "Used", "Free", "Status"]
        Label {
            required property int index
            required property string modelData
            x: Theme.dluX(6) + 3 + window.columns[index]; y: Theme.dluY(4)
            width: implicitWidth; height: implicitHeight
            bold: false
            mnemonics: false
            text: modelData
        }
    }
    ListBox {
        id: driveList
        x: Theme.dluX(6); y: Theme.dluY(14); width: window.listWidth; height: Theme.dluY(64)
        mnemonic: "d"
        model: window.rows
        tabStops: window.columns
        onSelected: (index) => window.selectedPath = drives.volumes[index].path
        onActivated: window.toggleMount()
    }
    PushButton {
        id: mountButton
        x: window.buttonLeft; y: Theme.dluY(14); width: window.buttonWidth; height: Theme.dluY(14)
        text: window.selected && window.selected.state === "mounted" ? "&Unmount" : "&Mount"
        enabled: window.canToggle
        onClicked: window.toggleMount()
    }
    PushButton {
        id: refreshButton
        x: window.buttonLeft; y: Theme.dluY(31); width: window.buttonWidth; height: Theme.dluY(14)
        text: "&Refresh"
        enabled: !drives.busy
        onClicked: drives.refresh()
    }
    PushButton {
        id: closeButton
        x: window.buttonLeft; y: Theme.dluY(48); width: window.buttonWidth; height: Theme.dluY(14)
        text: "Close"
        onClicked: window.requestClose()
    }

    GroupBox {
        x: Theme.dluX(6); y: Theme.dluY(82); width: Theme.dluX(280); height: Theme.dluY(49)
        text: "Selected Drive"
    }
    // With nothing to show, why not.
    Label {
        x: Theme.dluX(12); y: Theme.dluY(94); width: Theme.dluX(268); height: implicitHeight
        visible: window.selected === null
        bold: false
        mnemonics: false
        text: !drives.available ? (drives.problem !== "" ? drives.problem : "Looking for the disk service...")
                                : "No removable drives are plugged in."
    }
    Repeater {
        model: window.selected === null ? [] : [
            { name: "Device:", value: window.selected.device
                  + (window.selected.driveName !== "" || window.selected.kind !== ""
                     ? " (" + [window.selected.driveName, window.selected.kind].filter(function (part) {
                           return part !== "" }).join(", ") + ")" : "") },
            { name: "File system:", value: (window.selected.fileSystem !== "" ? window.selected.fileSystem : "None")
                  + (window.selected.total >= 0 ? ", " + drives.sizeText(window.selected.total) + " in all" : "") },
            { name: window.selected.state === "mounted" ? "Mounted on:" : "Status:",
              value: window.selected.state === "mounted" ? window.selected.mountPoint
                   : window.selected.state === "encrypted" ? "Encrypted. Drives cannot unlock it."
                   : window.selected.state === "unformatted" ? "It has no file system to mount."
                   : "Not mounted" }
        ]
        Item {
            id: line
            required property int index
            required property var modelData
            x: Theme.dluX(12); y: Theme.dluY(94 + 11 * index)
            width: Theme.dluX(268); height: caption.height
            clip: true

            Label {
                id: caption
                width: implicitWidth; height: implicitHeight
                bold: false
                mnemonics: false
                text: line.modelData.name
            }
            Label {
                x: Theme.dluX(50)
                width: implicitWidth; height: implicitHeight
                bold: false
                mnemonics: false
                text: line.modelData.value
            }
        }
    }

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
            if (item === driveList)
                toggleMount()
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
