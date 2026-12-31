import QtQuick
import Win31DE

// Control Panel: a window of icons, one for each kind of setting, with the
// same items on its Settings menu and a line at the bottom saying what the
// selected one is for. Opening an item brings up its dialog box.
DesktopWindow {
    id: panel

    // Name (with its mnemonic), icon, what the status line says, and the
    // loader holding the dialog box.
    readonly property var applets: [
        { name: "&Color", icon: "color", info: "Changes the Windows screen colors", loader: colorLoader },
        { name: "&Fonts", icon: "fonts", info: "Adds and removes fonts and sets TrueType options", loader: fontsLoader },
        { name: "&Mouse", icon: "mouse", info: "Changes settings for your mouse", loader: mouseLoader },
        { name: "&Desktop", icon: "desktop", info: "Changes the look of your desktop", loader: desktopLoader },
        { name: "&Keyboard", icon: "keyboard", info: "Specifies the keyboard repeat rate and delay", loader: keyboardLoader },
        { name: "Date/&Time", icon: "datetime", info: "Changes the date and time of your computer's clock", loader: dateTimeLoader },
        { name: "C&ursors", icon: "cursors", info: "Changes the shapes of the mouse pointer", loader: cursorsLoader }
    ]
    property int currentIndex: 0
    property bool altPending: false
    signal exited()
    // An item changed something that needs the session started again.
    signal restartRequested()

    readonly property int fontHeight: Math.round(Theme.sansMetrics.height)
    readonly property int itemHeight: Theme.iconSize + fontHeight + (fontHeight >> 1)
    // Columns are as wide as the widest name. The original's widest was
    // "International", which is kept as the least so the icons sit as far
    // apart as they did there.
    readonly property int columnWidth: {
        var widest = Math.ceil(Theme.sansMetrics.advanceWidth("International"))
        for (var i = 0; i < applets.length; ++i)
            widest = Math.max(widest, Math.ceil(Theme.sansMetrics.advanceWidth(plain(applets[i].name))))
        return widest
    }
    // Room is always left for the scroll bar, so that its coming and going
    // does not change the number of columns.
    readonly property int columns: Math.max(1, Math.floor((menuBar.width - Theme.scrollBarSize) / columnWidth))
    readonly property bool darkWorkspace: Theme.appWorkspace.r + Theme.appWorkspace.g + Theme.appWorkspace.b <= 1.5

    function plain(name) { return name.replace("&", "") }
    function mnemonic(name) {
        var at = name.indexOf("&")
        return at >= 0 ? name.charAt(at + 1).toLowerCase() : ""
    }
    function openApplet(index) {
        if (index < 0 || index >= applets.length)
            return
        currentIndex = index
        var loader = applets[index].loader
        loader.active = true
        if (loader.item)
            loader.item.show()
    }
    function openNamed(name) {
        for (var i = 0; i < applets.length; ++i) {
            if (plain(applets[i].name).toLowerCase() === name.toLowerCase())
                openApplet(i)
        }
    }
    // The next item after the current one with this mnemonic, or failing
    // that this first letter.
    function selectByLetter(letter) {
        for (var pass = 0; pass < 2; ++pass) {
            for (var step = 1; step <= applets.length; ++step) {
                var index = (currentIndex + step) % applets.length
                var name = applets[index].name
                if (pass === 0 ? mnemonic(name) === letter : plain(name).charAt(0).toLowerCase() === letter) {
                    currentIndex = index
                    return true
                }
            }
        }
        return false
    }
    function move(dx, dy) {
        var index = currentIndex + dx + dy * columns
        if (index >= 0 && index < applets.length)
            currentIndex = index
    }
    function trigger(action) {
        if (action === "exit")
            requestClose()
        else if (action === "about")
            aboutDialog.show()
        else if (action.indexOf("open:") === 0)
            openApplet(parseInt(action.slice(5)))
    }
    function requestClose() { exited() }

    readonly property var menus: [
        { label: "&Settings", items: applets.map(function (entry, index) {
              return { label: entry.name + "...", action: "open:" + index }
          }).concat([{ separator: true }, { label: "E&xit", action: "exit" }]) },
        { label: "&Help", items: [
            { label: "&Contents", action: "help", enabled: false },
            { label: "&Search for Help On...", action: "help", enabled: false },
            { label: "&How to Use Help", action: "help", enabled: false },
            { separator: true },
            { label: "&About Control Panel...", action: "about" }
        ] }
    ]

    title: "Control Panel"
    iconKind: "control"
    maxBox: false
    x: 96
    y: 72
    width: 430
    height: 240
    minimumWidth: 200
    minimumHeight: topInset + bottomInset + Theme.menuHeight + status.height + 40
    clientColor: Theme.appWorkspace

    onActiveFocusChanged: altPending = false
    Connections {
        target: WindowManager
        function onDismissPopups() { panel.altPending = false }
    }

    MenuBar {
        id: menuBar
        width: parent.width
        height: implicitHeight
        z: 2
        menus: panel.menus
        onTriggered: (action) => panel.trigger(action)
        onClosed: WindowManager.refocus()
    }

    Flickable {
        id: list
        y: menuBar.height
        width: parent.width - (scroll.visible ? scroll.width - 1 : 0)
        height: parent.height - menuBar.height - status.height + 1
        contentHeight: Math.ceil(panel.applets.length / panel.columns) * panel.itemHeight
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds

        Repeater {
            model: panel.applets

            Item {
                id: cell
                required property int index
                required property var modelData
                readonly property bool current: index === panel.currentIndex

                x: (index % panel.columns) * panel.columnWidth
                y: Math.floor(index / panel.columns) * panel.itemHeight
                width: panel.columnWidth
                height: panel.itemHeight

                AppIcon {
                    x: Math.floor((cell.width - width) / 2)
                    y: panel.fontHeight >> 1
                    kind: cell.modelData.icon
                }
                Rectangle {
                    visible: cell.current
                    x: caption.x
                    y: caption.y
                    width: caption.width
                    height: caption.height
                    color: Theme.activeCaption
                }
                Label {
                    id: caption
                    x: Math.floor((cell.width - width) / 2)
                    y: (panel.fontHeight >> 1) + Theme.iconSize
                    width: implicitWidth
                    height: implicitHeight
                    text: panel.plain(cell.modelData.name)
                    bold: false
                    mnemonics: false
                    color: cell.current ? Theme.captionText : panel.darkWorkspace ? "#ffffff" : "#000000"
                }
                MouseArea {
                    anchors.fill: parent
                    onPressed: panel.currentIndex = cell.index
                    onDoubleClicked: panel.openApplet(cell.index)
                }
            }
        }
    }
    ScrollBar {
        id: scroll
        flickable: list
        x: parent.width - width + 1
        y: list.y - 1
        height: list.height + 1
        step: panel.itemHeight
        visible: scrollable
    }

    // The line that says what the selected item does.
    Rectangle {
        id: status
        x: -1
        y: parent.height - height + 1
        width: parent.width + 2
        height: panel.fontHeight + 6 + 2 + 2
        color: Theme.buttonFace
        border.color: Theme.windowFrame
        border.width: 1

        Item {
            id: well
            x: 1 + 9
            y: 1 + 3
            width: parent.width - 2 - 18
            height: parent.height - 2 - 6
            clip: true

            Label {
                x: 2
                width: implicitWidth
                height: implicitHeight
                text: panel.applets[panel.currentIndex].info
                bold: false
                mnemonics: false
                color: Theme.buttonText
            }
        }
        Rectangle { x: well.x - 1; y: well.y - 1; width: well.width + 1; height: 1; color: Theme.buttonShadow }
        Rectangle { x: well.x - 1; y: well.y - 1; width: 1; height: well.height + 1; color: Theme.buttonShadow }
        Rectangle { x: well.x - 1; y: well.y + well.height; width: well.width + 2; height: 1; color: Theme.buttonHighlight }
        Rectangle { x: well.x + well.width; y: well.y - 1; width: 1; height: well.height + 2; color: Theme.buttonHighlight }
    }

    Loader { id: colorLoader; active: false; sourceComponent: ColorDialog {} }
    Loader { id: fontsLoader; active: false; sourceComponent: FontsDialog { onRestartRequested: panel.restartRequested() } }
    Loader { id: mouseLoader; active: false; sourceComponent: MouseDialog {} }
    Loader { id: desktopLoader; active: false; sourceComponent: DesktopDialog {} }
    Loader { id: keyboardLoader; active: false; sourceComponent: KeyboardDialog {} }
    Loader { id: dateTimeLoader; active: false; sourceComponent: DateTimeDialog {} }
    Loader { id: cursorsLoader; active: false; sourceComponent: CursorsDialog {} }
    AboutDialog { id: aboutDialog; program: "Control Panel"; iconKind: "control" }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Alt) {
            altPending = true
            return
        }
        altPending = false
        var letter = WindowManager.keyLetter(event)
        if (event.modifiers & Qt.AltModifier) {
            if (letter === "" || !menuBar.openMnemonic(letter))
                return
        } else if (event.key === Qt.Key_F10) menuBar.arm(0)
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) openApplet(currentIndex)
        else if (event.key === Qt.Key_Left) move(-1, 0)
        else if (event.key === Qt.Key_Right) move(1, 0)
        else if (event.key === Qt.Key_Up) move(0, -1)
        else if (event.key === Qt.Key_Down) move(0, 1)
        else if (event.key === Qt.Key_Home) currentIndex = 0
        else if (event.key === Qt.Key_End) currentIndex = applets.length - 1
        else if (letter === "" || !selectByLetter(letter)) return
        event.accepted = true
    }
    Keys.onReleased: (event) => {
        if (event.key === Qt.Key_Alt && altPending) {
            altPending = false
            menuBar.arm(0)
            event.accepted = true
        }
    }
}
