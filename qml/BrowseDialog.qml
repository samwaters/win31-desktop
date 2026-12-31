import QtQuick

// Browse: choose a program (or, for Change Icon, an image file). Besides the
// files of a directory it can list the installed applications, which is how
// an application's name, icon and command reach a new program item.
DialogWindow {
    id: dialog

    property string mode: "programs"        // "programs", "icons" or "cursors"
    property string directory: ""
    property string parentDirectory: ""
    property var files: []
    property var applications: []
    property var callback: null
    readonly property var types: mode === "icons" ? ["Icon Files", "All Files (*)"]
                               : mode === "cursors" ? ["Cursor Files", "All Files (*)"]
                               : ["Programs", "Installed Applications", "All Files (*)"]
    readonly property bool listingApplications: mode === "programs" && typeBox.currentIndex === 1

    function show(kind, onChosen) {
        mode = kind
        callback = onChosen
        typeBox.model = types
        typeBox.currentIndex = 0
        volumeBox.model = desktopServices.volumes()
        volumeBox.currentIndex = -1
        fileName.text = ""
        list(directory !== "" ? directory : kind === "icons" ? "/usr/share/pixmaps"
                                          : kind === "cursors" ? "/usr/share/icons" : "/usr/bin")
        open()
    }
    function list(path) {
        var allFiles = mode !== "programs" || typeBox.currentIndex === 2
        var listing = desktopServices.listDirectory(path, !allFiles)
        directory = listing.path
        parentDirectory = listing.parent
        var names = listing.files
        if (mode === "icons" && typeBox.currentIndex === 0)
            names = names.filter(function (name) { return /\.(png|svg|xpm|ico|bmp|jpe?g)$/i.test(name) })
        // Windows cursors end in .cur; those of an X cursor theme have no
        // ending at all.
        if (mode === "cursors" && typeBox.currentIndex === 0)
            names = names.filter(function (name) { return /\.(cur|ico)$/i.test(name) || name.indexOf(".") < 0 })
        files = names
        directories.model = (listing.parent !== "" ? ["[..]"] : []).concat(listing.directories)
        directories.currentIndex = -1
        refresh()
    }
    function refresh() {
        if (listingApplications) {
            applications = desktopServices.applications()
            fileList.model = applications.map(function (entry) { return entry.name })
        } else {
            fileList.model = files
        }
        fileList.currentIndex = -1
    }
    function quoted(path) {
        return /[\s"'\\]/.test(path) ? '"' + path.replace(/(["\\])/g, "\\$1") + '"' : path
    }
    function finish(result) {
        var handler = callback
        callback = null
        close()
        if (handler)
            handler(result)
    }
    function openDirectory(index) {
        var name = directories.model[index]
        list(name === "[..]" ? parentDirectory : directory + (directory === "/" ? "" : "/") + name)
    }

    title: "Browse"
    clientWidth: Theme.dluX(264)
    clientHeight: Theme.dluY(134)
    focusChain: [fileName, fileList, directories, typeBox, volumeBox, okButton, cancelButton, helpButton]
    initialFocus: fileName
    onAccepted: {
        if (directories.activeFocus && directories.currentIndex >= 0) {
            openDirectory(directories.currentIndex)
            return
        }
        if (listingApplications) {
            if (fileList.currentIndex < 0)
                return
            var entry = applications[fileList.currentIndex]
            finish({ command: entry.command, name: entry.name, icon: entry.icon,
                     terminal: entry.terminal, workingDir: entry.workingDir, path: "" })
            return
        }
        var name = fileName.text.trim()
        if (name === "")
            return
        var path = name.charAt(0) === "/" || name.charAt(0) === "~"
            ? name : directory + (directory === "/" ? "" : "/") + name
        if (desktopServices.isDirectory(path)) {
            // A directory was typed: show it instead of choosing it.
            fileName.text = ""
            list(path)
            return
        }
        finish({ command: quoted(path), path: path, terminal: false })
    }
    onRejected: close()

    Label { x: Theme.dluX(6); y: Theme.dluY(6); width: implicitWidth; height: implicitHeight; text: "File &Name:" }
    EditField {
        id: fileName
        x: Theme.dluX(6); y: Theme.dluY(16); width: Theme.dluX(90); height: Theme.dluY(12)
        mnemonic: "n"
        enabled: !dialog.listingApplications
    }
    ListBox {
        id: fileList
        x: Theme.dluX(6); y: Theme.dluY(32); width: Theme.dluX(90); height: Theme.dluY(68)
        bold: true
        onSelected: (index) => {
            if (!dialog.listingApplications && index >= 0)
                fileName.text = dialog.files[index]
        }
        onActivated: dialog.accepted()
    }

    Label { x: Theme.dluX(110); y: Theme.dluY(6); width: implicitWidth; height: implicitHeight; text: "&Directories:" }
    Item {
        x: Theme.dluX(110); y: Theme.dluY(18); width: Theme.dluX(92); height: Theme.dluY(9)
        clip: true
        Label {
            // Long paths keep their end in view.
            x: Math.min(0, parent.width - implicitWidth)
            width: implicitWidth
            height: implicitHeight
            text: dialog.directory
            mnemonics: false
        }
    }
    ListBox {
        id: directories
        x: Theme.dluX(110); y: Theme.dluY(32); width: Theme.dluX(92); height: Theme.dluY(68)
        mnemonic: "d"
        enabled: !dialog.listingApplications
        onActivated: (index) => dialog.openDirectory(index)
    }

    Label { x: Theme.dluX(6); y: Theme.dluY(104); width: implicitWidth; height: implicitHeight; text: "List Files of &Type:" }
    ComboBox {
        id: typeBox
        x: Theme.dluX(6); y: Theme.dluY(114); width: Theme.dluX(90); height: Theme.dluY(12)
        mnemonic: "t"
        onActivated: dialog.list(dialog.directory)
    }
    Label { x: Theme.dluX(110); y: Theme.dluY(104); width: implicitWidth; height: implicitHeight; text: "Dri&ves:" }
    ComboBox {
        id: volumeBox
        x: Theme.dluX(110); y: Theme.dluY(114); width: Theme.dluX(92); height: Theme.dluY(12)
        mnemonic: "v"
        enabled: !dialog.listingApplications
        onActivated: (index) => dialog.list(model[index])
    }

    PushButton {
        id: okButton
        x: Theme.dluX(208); y: Theme.dluY(6); width: Theme.dluX(50); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(208); y: Theme.dluY(24); width: Theme.dluX(50); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(208); y: Theme.dluY(46); width: Theme.dluX(50); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }
}
