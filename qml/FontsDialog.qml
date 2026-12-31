import QtQuick
import Win31DE

// Control Panel's Fonts item: the installed fonts with a sample of the one
// selected, and the Add Fonts, Remove Font and TrueType boxes. The fonts are
// fontconfig's; `fonts` (the font catalogue) does the adding and removing.
DialogWindow {
    id: dialog

    property var entries: []
    property bool changed: false
    readonly property var selection: fontList.selection
    readonly property var current: selection.length === 1 && selection[0] < entries.length ? entries[selection[0]] : null
    readonly property string sampleText: "AaBbCcXxYyZz 123"
    // Remove works through the selected fonts one at a time.
    property var removeQueue: []
    property bool removeAll: false
    property bool filesKept: false
    signal restartRequested()

    function show() {
        changed = false
        reload([])
        open()
        if (entries.length === 0)
            messageBox.ask("Control Panel", "No fonts are installed. The Add Fonts dialog box will appear so that "
                           + "you can install fonts.", ["OK"], function () { addDialog.show() })
    }
    // Lists the installed fonts again and selects those named.
    function reload(names) {
        entries = fonts.installed()
        fontList.model = entries.map(function (entry) { return entry.name })
        fontList.clearSelection()
        fontList.currentIndex = -1
        var rows = []
        for (var i = 0; i < entries.length; ++i)
            if (names.indexOf(entries[i].name) >= 0)
                rows.push(i)
        if (rows.length > 0) {
            fontList.select(rows[0])
            fontList.selection = rows
        } else if (entries.length > 0) {
            fontList.select(0)
        }
    }

    function startRemove() {
        removeQueue = selection.map(function (row) { return dialog.entries[row] })
        removeAll = false
        filesKept = false
        deleteCheck.checked = false
        nextRemove()
    }
    function dropFirst() {
        var queue = removeQueue.slice()
        var font = queue.shift()
        removeQueue = queue
        return font
    }
    // Removes the first font waiting. False if it stopped to show a message.
    function removeOne() {
        var font = dropFirst()
        var result = fonts.remove(font, deleteCheck.checked)
        if (result === 0) {
            messageBox.ask("Control Panel", "Unable to remove the " + font.name + " font.", ["OK"],
                           function () { dialog.nextRemove() })
            return false
        }
        if (result === 2)
            filesKept = true
        changed = true
        return true
    }
    function nextRemove() {
        while (removeAll && removeQueue.length > 0) {
            if (!removeOne())
                return
        }
        if (removeQueue.length === 0) {
            finishRemove()
            return
        }
        removeDialog.fontName = removeQueue[0].name
        removeDialog.open()
    }
    function finishRemove() {
        removeQueue = []
        reload([])
        if (filesKept)
            messageBox.ask("Control Panel", "The font was removed, but its file could not be deleted from the disk.",
                           ["OK"], null)
    }

    title: "Fonts"
    clientWidth: Theme.dluX(246)
    clientHeight: Theme.dluY(188)
    focusChain: [fontList, closeButton, removeButton, addButton, trueTypeButton, helpButton]
    initialFocus: fontList
    onAccepted: close()
    onRejected: close()

    MessageDialog { id: messageBox }

    Label { x: Theme.dluX(4); y: Theme.dluY(2); width: implicitWidth; height: implicitHeight; text: "Installed &Fonts:" }
    ListBox {
        id: fontList
        x: Theme.dluX(4); y: Theme.dluY(12); width: Theme.dluX(181); height: Theme.dluY(56)
        mnemonic: "f"
        multiSelect: true
    }

    Label { x: Theme.dluX(4); y: Theme.dluY(71); width: implicitWidth; height: implicitHeight; text: "&Sample" }
    Rectangle {
        id: sampleBox
        x: Theme.dluX(4); y: Theme.dluY(82); width: Theme.dluX(181); height: Theme.dluY(56)
        color: Theme.window
        border.color: Theme.windowFrame
        border.width: 1

        // Every file of the font is loaded, so that each size of a bitmap
        // font kept in a file of its own can be shown.
        Repeater {
            id: loaders
            model: dialog.current ? dialog.current.files.slice(0, 16) : []
            Item {
                id: face
                required property string modelData
                readonly property alias name: loader.name
                readonly property bool ready: loader.status === FontLoader.Ready
                FontLoader { id: loader; source: "file://" + encodeURI(face.modelData) }
            }
        }
        readonly property string family: {
            for (var i = 0; i < loaders.count; ++i) {
                var item = loaders.itemAt(i)
                if (item && item.ready)
                    return item.name
            }
            return ""
        }
        // A scalable font is shown once, at 24 points; a bitmap font at
        // each of its sizes.
        readonly property var sizes: !dialog.current || family === "" ? []
            : dialog.current.scalable || dialog.current.sizes.length === 0 ? [32] : dialog.current.sizes

        Flickable {
            id: sampleView
            x: 1; y: 1
            width: parent.width - 2 - (sampleScroll.visible ? sampleScroll.width - 1 : 0)
            height: parent.height - 2
            clip: true
            interactive: false
            contentHeight: sampleLines.height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: sampleLines
                x: 3
                Repeater {
                    model: sampleBox.sizes
                    Text {
                        required property int modelData
                        text: dialog.sampleText
                        color: Theme.windowText
                        font.family: sampleBox.family
                        font.styleName: dialog.current ? dialog.current.style : ""
                        font.pixelSize: modelData
                        renderType: Text.NativeRendering
                        textFormat: Text.PlainText
                    }
                }
            }
        }
        ScrollBar {
            id: sampleScroll
            flickable: sampleView
            x: parent.width - width
            height: parent.height
            step: 16
            visible: scrollable
        }
    }

    Label {
        x: Theme.dluX(5); y: Theme.dluY(142)
        width: Theme.dluX(179); height: implicitHeight
        wrapWidth: Theme.dluX(179)
        horizontalAlignment: Text.AlignHCenter
        mnemonics: false
        text: dialog.selection.length === 0 ? "No fonts are selected."
            : dialog.selection.length > 1 ? "Windows cannot display samples of more than one font at a time. "
                                            + "Select the font you want to see."
            : !dialog.current ? ""
            : dialog.current.scalable ? "This is a scalable " + dialog.current.format + " font that can be displayed "
                                        + "on the screen and printed on your printer."
            : "This is a screen or plotter font."
    }
    Label {
        x: Theme.dluX(5); y: Theme.dluY(172); width: implicitWidth; height: implicitHeight
        mnemonics: false
        text: dialog.current ? "The size of the font on the disk is:  " + dialog.current.kilobytes + " KB." : ""
    }

    PushButton {
        id: closeButton
        x: Theme.dluX(190); y: Theme.dluY(6); width: Theme.dluX(50); height: Theme.dluY(14)
        text: dialog.changed ? "Close" : "Cancel"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: removeButton
        x: Theme.dluX(190); y: Theme.dluY(26); width: Theme.dluX(50); height: Theme.dluY(14)
        text: "&Remove"
        enabled: dialog.selection.length > 0
        onClicked: dialog.startRemove()
    }
    PushButton {
        id: addButton
        x: Theme.dluX(190); y: Theme.dluY(43); width: Theme.dluX(50); height: Theme.dluY(14)
        text: "&Add..."
        onClicked: addDialog.show()
    }
    PushButton {
        id: trueTypeButton
        x: Theme.dluX(190); y: Theme.dluY(60); width: Theme.dluX(50); height: Theme.dluY(14)
        text: "&TrueType..."
        onClicked: trueTypeDialog.show()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(190); y: Theme.dluY(77); width: Theme.dluX(50); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }

    // "Are you sure you want to remove the ... font?"
    DialogWindow {
        id: removeDialog

        property string fontName: ""

        title: "Remove Font"
        clientWidth: Theme.dluX(245)
        clientHeight: Theme.dluY(65)
        focusChain: [yesButton, yesAllButton, noButton, removeCancel, deleteCheck]
        initialFocus: yesButton
        onAccepted: yesButton.clicked()
        onRejected: removeCancel.clicked()

        AppIcon { x: Theme.dluX(8); y: Theme.dluY(8); kind: "exclamation" }
        Label {
            x: Theme.dluX(35); y: Theme.dluY(8)
            width: Theme.dluX(190); height: implicitHeight
            wrapWidth: Theme.dluX(190)
            mnemonics: false
            text: "Are you sure you want to remove the " + removeDialog.fontName + " font?"
        }
        CheckBox {
            id: deleteCheck
            x: Theme.dluX(65); y: Theme.dluY(29); width: Theme.dluX(115); height: Theme.dluY(12)
            text: "&Delete Font File From Disk"
        }
        PushButton {
            id: yesButton
            x: Theme.dluX(33); y: Theme.dluY(47); width: Theme.dluX(40); height: Theme.dluY(14)
            text: "&Yes"
            isDefault: !removeDialog.buttonFocused
            onClicked: {
                removeDialog.close()
                if (dialog.removeOne())
                    dialog.nextRemove()
            }
        }
        PushButton {
            id: yesAllButton
            x: Theme.dluX(79); y: Theme.dluY(47); width: Theme.dluX(40); height: Theme.dluY(14)
            text: "Yes to &All"
            onClicked: {
                removeDialog.close()
                dialog.removeAll = true
                dialog.nextRemove()
            }
        }
        PushButton {
            id: noButton
            x: Theme.dluX(125); y: Theme.dluY(47); width: Theme.dluX(40); height: Theme.dluY(14)
            text: "&No"
            onClicked: {
                removeDialog.close()
                dialog.dropFirst()
                dialog.nextRemove()
            }
        }
        PushButton {
            id: removeCancel
            x: Theme.dluX(171); y: Theme.dluY(47); width: Theme.dluX(40); height: Theme.dluY(14)
            text: "Cancel"
            onClicked: {
                removeDialog.close()
                dialog.finishRemove()
            }
        }
    }

    // The fonts in a directory, to add to those installed.
    DialogWindow {
        id: addDialog

        property string directory: ""
        property string parentDirectory: ""
        property var found: []
        property bool scanning: false
        property string status: ""
        property var addQueue: []
        property var added: []

        function show() {
            volumeBox.model = desktopServices.volumes()
            volumeBox.currentIndex = -1
            copyCheck.checked = true
            added = []
            open()
            list(directory !== "" ? directory : "~")
        }
        function list(path) {
            var listing = desktopServices.listDirectory(path, false)
            directory = listing.path
            parentDirectory = listing.parent
            directories.model = (listing.parent !== "" ? ["[..]"] : [])
                .concat(listing.directories.map(function (name) { return "[" + name + "]" }))
            directories.currentIndex = -1
            found = []
            foundList.model = []
            foundList.clearSelection()
            foundList.currentIndex = -1
            scanning = true
            status = "Retrieving font names: 00%"
            fonts.scan(directory)
        }
        function openDirectory(index) {
            if (index < 0)
                return
            if (parentDirectory !== "" && index === 0) {
                list(parentDirectory)
                return
            }
            var name = String(directories.model[index]).slice(1, -1)
            list(directory === "/" ? "/" + name : directory + "/" + name)
        }
        // The path, cut from the left until it fits beside its label.
        function shortPath(path) {
            var room = Theme.dluX(92)
            if (pathMetrics.advanceWidth(path) <= room)
                return path
            var parts = path.split("/")
            while (parts.length > 1) {
                parts.shift()
                var shorter = ".../" + parts.join("/")
                if (pathMetrics.advanceWidth(shorter) <= room)
                    return shorter
            }
            return ".../" + parts[0]
        }
        function finish() {
            fonts.cancelScan()
            close()
            if (added.length > 0) {
                dialog.changed = true
                dialog.reload(added)
            }
        }
        function startAdd() {
            addQueue = foundList.selection.map(function (row) { return addDialog.found[row] })
            nextAdd()
        }
        function nextAdd() {
            while (addQueue.length > 0) {
                var queue = addQueue.slice()
                var font = queue.shift()
                addQueue = queue
                var problem = ""
                var heading = "Control Panel"
                if (font.format === "TrueType" && !fonts.trueTypeEnabled) {
                    problem = "TrueType fonts are disabled.\n\nTo use TrueType fonts, select the Enable TrueType "
                        + "Fonts check box in the TrueType dialog box, and then restart Windows before installing "
                        + "TrueType fonts."
                } else {
                    var result = fonts.add(font, copyCheck.checked)
                    if (result === "installed") {
                        problem = "The " + font.name + " font is already installed.\n\nTo install a new version, "
                            + "first remove the old version."
                    } else if (result === "copy") {
                        problem = "Unable to copy " + String(font.files[0]).split("/").pop() + "."
                    } else if (result === "invalid") {
                        heading = "Unable to install the font"
                        problem = "Unable to install the " + font.name + " font. The font file may be damaged.\n\n"
                            + "Check with your font vendor about obtaining a new file."
                    } else {
                        added = added.concat([font.name])
                    }
                }
                if (problem !== "") {
                    messageBox.ask(heading, problem, ["OK"], function () { addDialog.nextAdd() })
                    return
                }
            }
            finish()
        }

        title: "Add Fonts"
        clientWidth: Theme.dluX(264)
        clientHeight: Theme.dluY(178)
        focusChain: [foundList, directories, volumeBox, copyCheck, addOk, addCancel, selectAllButton, addHelp]
        initialFocus: foundList
        onAccepted: {
            if (directories.activeFocus && directories.currentIndex >= 0)
                openDirectory(directories.currentIndex)
            else if (addOk.enabled)
                startAdd()
        }
        onRejected: finish()

        FontMetrics { id: pathMetrics; font: Theme.dialogFont }
        Connections {
            target: fonts
            enabled: addDialog.isOpen
            function onScanProgress(percent) {
                if (addDialog.scanning)
                    addDialog.status = "Retrieving font names: " + (percent < 10 ? "0" : "") + percent + "%"
            }
            function onScanned(directory, list) {
                if (directory !== addDialog.directory)
                    return
                addDialog.scanning = false
                addDialog.status = ""
                addDialog.found = list
                foundList.model = list.length > 0 ? list.map(function (entry) { return entry.name })
                                                  : ["No fonts found."]
                foundList.clearSelection()
                foundList.currentIndex = -1
            }
        }

        Label { x: Theme.dluX(6); y: Theme.dluY(6); width: implicitWidth; height: implicitHeight; text: "List of &Fonts:" }
        ListBox {
            id: foundList
            x: Theme.dluX(6); y: Theme.dluY(16); width: Theme.dluX(191); height: Theme.dluY(68)
            mnemonic: "f"
            multiSelect: true
            enabled: addDialog.found.length > 0
        }
        Label {
            x: Theme.dluX(105); y: Theme.dluY(87); width: implicitWidth; height: implicitHeight
            mnemonics: false
            text: addDialog.status
        }

        Label { x: Theme.dluX(6); y: Theme.dluY(87); width: implicitWidth; height: implicitHeight; text: "&Directories:" }
        Label {
            x: Theme.dluX(6); y: Theme.dluY(97); width: implicitWidth; height: implicitHeight
            mnemonics: false
            text: addDialog.shortPath(addDialog.directory)
        }
        ListBox {
            id: directories
            x: Theme.dluX(6); y: Theme.dluY(109); width: Theme.dluX(92); height: Theme.dluY(64)
            mnemonic: "d"
            onActivated: (index) => addDialog.openDirectory(index)
        }

        Label { x: Theme.dluX(105); y: Theme.dluY(98); width: implicitWidth; height: implicitHeight; text: "Dri&ves:" }
        ComboBox {
            id: volumeBox
            x: Theme.dluX(105); y: Theme.dluY(108); width: Theme.dluX(92); height: Theme.dluY(12)
            mnemonic: "v"
            onActivated: (index) => addDialog.list(model[index])
        }
        CheckBox {
            id: copyCheck
            x: Theme.dluX(105); y: Theme.dluY(161); width: Theme.dluX(150); height: Theme.dluY(12)
            text: "&Copy Fonts to Windows Directory"
            checked: true
        }

        PushButton {
            id: addOk
            x: Theme.dluX(208); y: Theme.dluY(6); width: Theme.dluX(50); height: Theme.dluY(14)
            text: "OK"
            enabled: addDialog.found.length > 0 && foundList.selection.length > 0
            isDefault: !addDialog.buttonFocused
            onClicked: addDialog.startAdd()
        }
        PushButton {
            id: addCancel
            x: Theme.dluX(208); y: Theme.dluY(24); width: Theme.dluX(50); height: Theme.dluY(14)
            text: "Cancel"
            onClicked: addDialog.rejected()
        }
        PushButton {
            id: selectAllButton
            x: Theme.dluX(208); y: Theme.dluY(46); width: Theme.dluX(50); height: Theme.dluY(14)
            text: "&Select All"
            enabled: addDialog.found.length > 0
            onClicked: {
                foundList.selectAll()
                foundList.forceActiveFocus()
            }
        }
        PushButton {
            id: addHelp
            x: Theme.dluX(208); y: Theme.dluY(64); width: Theme.dluX(50); height: Theme.dluY(14)
            text: "&Help"
            enabled: false
        }
    }

    // The TrueType options, which are rules in the user's font settings.
    DialogWindow {
        id: trueTypeDialog

        function show() {
            enableCheck.checked = fonts.trueTypeEnabled
            onlyCheck.checked = fonts.trueTypeEnabled && fonts.trueTypeOnly
            open()
        }

        title: "TrueType"
        clientWidth: Theme.dluX(250)
        clientHeight: Theme.dluY(65)
        focusChain: [enableCheck, onlyCheck, trueTypeOk, trueTypeCancel, trueTypeHelp]
        initialFocus: enableCheck
        onAccepted: {
            var enabledBefore = fonts.trueTypeEnabled
            var differs = enableCheck.checked !== enabledBefore || onlyCheck.checked !== fonts.trueTypeOnly
            close()
            if (!differs)
                return
            fonts.setTrueType(enableCheck.checked, onlyCheck.checked)
            dialog.changed = true
            dialog.reload([])
            if (enableCheck.checked !== enabledBefore)
                restartDialog.open()
        }
        onRejected: close()

        GroupBox {
            x: Theme.dluX(4); y: Theme.dluY(6); width: Theme.dluX(196); height: Theme.dluY(50)
            text: "TrueType Options"
        }
        CheckBox {
            id: enableCheck
            x: Theme.dluX(10); y: Theme.dluY(20); width: Theme.dluX(120); height: Theme.dluY(12)
            text: "&Enable TrueType Fonts"
            onToggled: {
                if (!checked)
                    onlyCheck.checked = false
            }
        }
        CheckBox {
            id: onlyCheck
            x: Theme.dluX(10); y: Theme.dluY(35); width: Theme.dluX(185); height: Theme.dluY(12)
            text: "&Show Only TrueType Fonts in Applications"
            enabled: enableCheck.checked
        }
        PushButton {
            id: trueTypeOk
            x: Theme.dluX(205); y: Theme.dluY(6); width: Theme.dluX(40); height: Theme.dluY(14)
            text: "OK"
            isDefault: !trueTypeDialog.buttonFocused
            onClicked: trueTypeDialog.accepted()
        }
        PushButton {
            id: trueTypeCancel
            x: Theme.dluX(205); y: Theme.dluY(24); width: Theme.dluX(40); height: Theme.dluY(14)
            text: "Cancel"
            onClicked: trueTypeDialog.rejected()
        }
        PushButton {
            id: trueTypeHelp
            x: Theme.dluX(205); y: Theme.dluY(44); width: Theme.dluX(40); height: Theme.dluY(14)
            text: "&Help"
            enabled: false
        }
    }

    // Shown when TrueType fonts are turned on or off.
    DialogWindow {
        id: restartDialog

        title: "System Setting Change"
        clientWidth: Theme.dluX(225)
        clientHeight: Theme.dluY(65)
        focusChain: [laterButton, restartButton]
        initialFocus: laterButton
        onAccepted: (restartButton.activeFocus ? restartButton : laterButton).clicked()
        onRejected: close()

        AppIcon { x: Theme.dluX(8); y: Theme.dluY(14); kind: "exclamation" }
        Label {
            x: Theme.dluX(35); y: Theme.dluY(6)
            width: Theme.dluX(160); height: implicitHeight
            wrapWidth: Theme.dluX(160)
            mnemonics: false
            text: "Your TrueType setting has changed.\n\nYou will need to quit and restart Windows so that the new "
                + "setting(s) can take effect."
        }
        PushButton {
            id: laterButton
            x: Theme.dluX(30); y: Theme.dluY(45); width: Theme.dluX(80); height: Theme.dluY(14)
            text: "&Don't Restart Now"
            isDefault: !restartDialog.buttonFocused
            onClicked: restartDialog.close()
        }
        PushButton {
            id: restartButton
            x: Theme.dluX(115); y: Theme.dluY(45); width: Theme.dluX(80); height: Theme.dluY(14)
            text: "&Restart Now"
            onClicked: {
                restartDialog.close()
                dialog.restartRequested()
            }
        }
    }
}
