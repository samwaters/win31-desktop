import QtQuick
import Win31DE

// Control Panel's Color item. A colour scheme is chosen by name, or, with the
// palette opened, made up one screen element at a time. Everything is tried
// on the sample picture only; OK puts the colours on the real desktop.
DialogWindow {
    id: dialog

    // The screen elements in the order schemes list them: the name shown,
    // and the name the colour is saved under.
    readonly property var elements: [
        ["Desktop", "Background"], ["Application Workspace", "AppWorkspace"], ["Window Background", "Window"],
        ["Window Text", "WindowText"], ["Menu Bar", "Menu"], ["Menu Text", "MenuText"],
        ["Active Title Bar", "ActiveTitle"], ["Inactive Title Bar", "InactiveTitle"],
        ["Active Title Bar Text", "TitleText"], ["Active Border", "ActiveBorder"],
        ["Inactive Border", "InactiveBorder"], ["Window Frame", "WindowFrame"], ["Scroll Bars", "Scrollbar"],
        ["Button Face", "ButtonFace"], ["Button Shadow", "ButtonShadow"], ["Button Text", "ButtonText"],
        ["Disabled Text", "GrayText"], ["Highlight", "Hilight"], ["Highlighted Text", "HilightText"],
        ["Inactive Title Bar Text", "InactiveTitleText"], ["Button Highlight", "ButtonHilight"]
    ]
    // The order the Screen Element list shows them in.
    readonly property var listOrder: [0, 1, 2, 3, 4, 5, 6, 7, 8, 19, 9, 10, 11, 12, 13, 14, 15, 20, 16, 17, 18]
    readonly property string defaultName: "Windows Default"
    readonly property string defaultScheme:
        "C0C0C0,FFFFFF,FFFFFF,0,FFFFFF,0,800000,FFFFFF,FFFFFF,C0C0C0,C0C0C0,0,C0C0C0,C0C0C0,808080,0,C0C0C0,800000,FFFFFF,0,FFFFFF"
    // Each value is blue, green and red in hexadecimal, as the original
    // wrote its schemes.
    readonly property var stockSchemes: [
        ["Arizona", "804000,FFFFFF,FFFFFF,0,FFFFFF,0,808040,C0C0C0,FFFFFF,4080FF,C0C0C0,0,C0C0C0,C0C0C0,808080,0,808080,808000,FFFFFF,0,FFFFFF"],
        ["Black Leather Jacket", "0,C0C0C0,FFFFFF,0,C0C0C0,0,800040,808080,FFFFFF,808080,808080,0,E0E0E0,C0C0C0,808080,0,808080,0,FFFFFF,0,FFFFFF"],
        ["Bordeaux", "400080,C0C0C0,FFFFFF,0,FFFFFF,0,800080,C0C0C0,FFFFFF,FF0080,C0C0C0,0,C0C0C0,C0C0C0,808080,0,808080,800080,FFFFFF,0,FFFFFF"],
        ["Cinnamon", "404080,C0C0C0,FFFFFF,0,FFFFFF,0,80,C0C0C0,FFFFFF,80,C0C0C0,0,C0C0C0,C0C0C0,808080,0,808080,80,FFFFFF,0,FFFFFF"],
        ["Designer", "7C7C3F,C0C0C0,FFFFFF,0,FFFFFF,0,808000,C0C0C0,FFFFFF,C0C0C0,C0C0C0,0,C0C0C0,C0C0C0,808080,0,C0C0C0,808000,0,0,FFFFFF"],
        ["Emerald City", "404000,C0C0C0,FFFFFF,0,C0C0C0,0,408000,808040,FFFFFF,408000,808040,0,C0C0C0,C0C0C0,808080,0,808080,8000,FFFFFF,0,FFFFFF"],
        ["Fluorescent", "0,FFFFFF,FFFFFF,0,FF00,0,FF00FF,C0C0C0,0,FF80,C0C0C0,0,C0C0C0,C0C0C0,808080,0,808080,0,FFFFFF,0,FFFFFF"],
        ["Hotdog Stand", "FFFF,FFFF,FF,FFFFFF,FFFFFF,0,0,FF,FFFFFF,FF,FF,0,C0C0C0,C0C0C0,808080,0,808080,0,FFFFFF,FFFFFF,FFFFFF"],
        ["LCD Default Screen Settings", "808080,C0C0C0,C0C0C0,0,C0C0C0,0,800000,C0C0C0,FFFFFF,800000,C0C0C0,0,C0C0C0,C0C0C0,7F8080,0,808080,800000,FFFFFF,0,FFFFFF"],
        ["LCD Reversed - Dark", "0,80,80,FFFFFF,8080,0,8080,800000,0,8080,800000,0,8080,C0C0C0,7F8080,0,C0C0C0,800000,FFFFFF,828282,FFFFFF"],
        ["LCD Reversed - Light", "800000,FFFFFF,FFFFFF,0,FFFFFF,0,808040,FFFFFF,0,C0C0C0,C0C0C0,800000,C0C0C0,C0C0C0,7F8080,0,808040,800000,FFFFFF,0,FFFFFF"],
        ["Mahogany", "404040,C0C0C0,FFFFFF,0,FFFFFF,0,40,C0C0C0,FFFFFF,C0C0C0,C0C0C0,0,C0C0C0,C0C0C0,808080,0,C0C0C0,80,FFFFFF,0,FFFFFF"],
        ["Monochrome", "C0C0C0,FFFFFF,FFFFFF,0,FFFFFF,0,0,C0C0C0,FFFFFF,C0C0C0,C0C0C0,0,808080,C0C0C0,808080,0,808080,0,FFFFFF,0,FFFFFF"],
        ["Ocean", "808000,408000,FFFFFF,0,FFFFFF,0,804000,C0C0C0,FFFFFF,C0C0C0,C0C0C0,0,C0C0C0,C0C0C0,808080,0,0,808000,0,0,FFFFFF"],
        ["Pastel", "C0FF82,80FFFF,FFFFFF,0,FFFFFF,0,FFFF80,FFFFFF,0,C080FF,FFFFFF,808080,C0C0C0,C0C0C0,808080,0,C0C0C0,FFFF00,0,0,FFFFFF"],
        ["Patchwork", "9544BB,C1FBFA,FFFFFF,0,FFFFFF,0,FFFF80,FFFFFF,0,64B14E,FFFFFF,0,C0C0C0,C0C0C0,808080,0,808080,FFFF00,0,0,FFFFFF"],
        ["Plasma Power Saver", "0,FF0000,0,FFFFFF,FF00FF,0,800000,C0C0C0,0,80,FFFFFF,C0C0C0,FF0000,C0C0C0,808080,0,C0C0C0,FFFFFF,0,0,FFFFFF"],
        ["Rugby", "C0C0C0,80FFFF,FFFFFF,0,FFFFFF,0,800000,FFFFFF,FFFFFF,80,FFFFFF,0,C0C0C0,C0C0C0,808080,0,808080,800000,FFFFFF,0,FFFFFF"],
        ["The Blues", "804000,C0C0C0,FFFFFF,0,FFFFFF,0,800000,C0C0C0,FFFFFF,C0C0C0,C0C0C0,0,C0C0C0,C0C0C0,808080,0,C0C0C0,800000,FFFFFF,0,FFFFFF"],
        ["Tweed", "6A619E,C0C0C0,FFFFFF,0,FFFFFF,0,408080,C0C0C0,FFFFFF,404080,C0C0C0,0,E0E0E0,C0C0C0,808080,0,C0C0C0,8080,0,0,FFFFFF"],
        ["Valentine", "C080FF,FFFFFF,FFFFFF,0,FFFFFF,0,8000FF,400080,FFFFFF,C080FF,C080FF,0,C0C0C0,C0C0C0,808080,0,808080,FF00FF,0,FFFFFF,FFFFFF"],
        ["Wingtips", "408080,C0C0C0,FFFFFF,0,FFFFFF,0,808080,FFFFFF,FFFFFF,4080,FFFFFF,0,808080,C0C0C0,808080,0,C0C0C0,808080,FFFFFF,0,FFFFFF"]
    ]
    // The forty-eight basic colours, as red, green and blue.
    readonly property var basicColors: [
        "#ff8080", "#ffffe8", "#80ff80", "#00ff80", "#80ffff", "#0080ff", "#ff80c0", "#ff80ff",
        "#ff0000", "#ffff80", "#80ff00", "#00ff40", "#00ffff", "#0080c0", "#8080c0", "#ff00ff",
        "#804040", "#ffff00", "#00ff00", "#008080", "#004080", "#8080ff", "#800040", "#ff0080",
        "#800000", "#ff8000", "#008000", "#008040", "#0000ff", "#0000a0", "#800080", "#8000ff",
        "#400000", "#804000", "#004000", "#004040", "#000080", "#000040", "#400040", "#400080",
        "#000000", "#808000", "#808040", "#808080", "#408080", "#c0c0c0", "#828282", "#ffffff"
    ]

    property var working: []          // the colours being chosen, in element order
    property var names: []            // scheme names; Windows Default first
    property var customColors: []
    property bool customChanged: false
    property bool expanded: false
    property int element: 0
    property int selectedBox: 0       // 0 to 47 basic, 48 to 63 custom
    property int customSlot: 0        // where Add Color puts the next colour

    function show() {
        if (!settings.flag("Colors", "SchemesListed", false)) {
            for (var i = 0; i < stockSchemes.length; ++i)
                settings.store("ColorSchemes", stockSchemes[i][0], stockSchemes[i][1])
            settings.store("Colors", "SchemesListed", true)
        }
        var live = []
        for (var e = 0; e < elements.length; ++e)
            live.push(liveColor(elements[e][1]))
        working = live
        expanded = false
        element = 0
        customChanged = false
        refreshSchemes(settings.text("Current", "ColorScheme", defaultName))
        open()
    }
    function liveColor(key) {
        for (var i = 0; i < Theme.colorNames.length; ++i) {
            if (Theme.colorNames[i][1] === key)
                return String(Theme[Theme.colorNames[i][0]])
        }
        return "#000000"
    }
    function refreshSchemes(select) {
        var list = settings.keys("ColorSchemes").filter(function (name) {
            return settings.text("ColorSchemes", name, "") !== ""
        })
        list.sort(function (a, b) { return a.toLowerCase().localeCompare(b.toLowerCase()) })
        names = [defaultName].concat(list)
        schemeCombo.model = names
        var index = -1
        for (var i = 0; i < names.length && select !== ""; ++i) {
            if (names[i].toLowerCase() === select.toLowerCase())
                index = i
        }
        schemeCombo.currentIndex = select === "" ? -1 : Math.max(0, index)
    }
    function schemeText(name) { return name === defaultName ? defaultScheme : settings.text("ColorSchemes", name, "") }
    // A scheme's values as colours. Missing ones keep the colour in use.
    function parse(text) {
        var parts = text.split(",")
        var list = []
        for (var i = 0; i < elements.length; ++i) {
            var found = i < parts.length ? /^\s*([0-9a-fA-F]+)/.exec(parts[i]) : null
            list.push(found ? fromBgr(parseInt(found[1], 16)) : liveColor(elements[i][1]))
        }
        return list
    }
    function fromBgr(value) {
        function two(v) { return (v < 16 ? "0" : "") + v.toString(16) }
        return "#" + two(value & 255) + two((value >> 8) & 255) + two((value >> 16) & 255)
    }
    function toBgr(name) {
        var value = parseInt(String(name).slice(1), 16)
        return (((value & 255) << 16) | (value & 0xff00) | ((value >> 16) & 255)).toString(16).toUpperCase()
    }
    function format(list) { return list.map(toBgr).join(",") }
    function same(a, b) {
        for (var i = 0; i < a.length; ++i) {
            if (String(a[i]).toLowerCase() !== String(b[i]).toLowerCase())
                return false
        }
        return a.length === b.length
    }
    function chooseScheme(index) {
        working = parse(schemeText(names[index]))
        matchBox()
    }
    function setElement(index) {
        if (index < 0 || index === element)
            return
        element = index
        elementCombo.currentIndex = listOrder.indexOf(index)
    }
    function boxColor(box) { return box < 48 ? basicColors[box] : customColors[box - 48] }
    // Moves the selection to the first box holding the element's colour.
    function matchBox() {
        if (!expanded)
            return
        for (var box = 0; box < 64; ++box) {
            if (String(boxColor(box)).toLowerCase() === String(working[element]).toLowerCase()) {
                selectedBox = box
                return
            }
        }
    }
    function pick(box, load) {
        if (load && selector.isOpen) {
            selector.loadColor(Qt.color(boxColor(box)))
            return
        }
        if (load)
            return
        selectedBox = box
        if (box >= 48)
            customSlot = box - 48
        var changed = working.slice()
        changed[element] = String(boxColor(box))
        working = changed
    }
    function expand() {
        var custom = []
        for (var i = 0; i < 16; ++i) {
            var text = settings.text("CustomColors", "Color" + String.fromCharCode(65 + i), "FFFFFF")
            custom.push(/^[0-9a-fA-F]+$/.test(text) ? fromBgr(parseInt(text, 16)) : "#ffffff")
        }
        customColors = custom
        customSlot = 0
        selectedBox = 0
        expanded = true
        element = 0
        elementCombo.currentIndex = 0
        matchBox()
        basicGrid.focusBox = selectedBox < 48 ? selectedBox : 0
        customGrid.focusBox = selectedBox >= 48 ? selectedBox - 48 : 0
        elementCombo.forceActiveFocus()
    }
    function addCustom(value) {
        var changed = customColors.slice()
        changed[customSlot] = String(value)
        customColors = changed
        customChanged = true
        // Down the column, then to the top of the next one.
        customSlot = customSlot < 8 ? customSlot + 8 : (customSlot - 8 + 1) % 8
    }
    function saveScheme(name) {
        settings.store("ColorSchemes", name, format(working))
        refreshSchemes(name)
    }
    function removeScheme() {
        var index = schemeCombo.currentIndex
        var name = names[index]
        if (index <= 0) {
            messageBox.ask("Control Panel", "Cannot remove the " + defaultName + " color scheme.", ["OK"], null)
            return
        }
        messageBox.ask("Control Panel", "Are you sure you want to remove the " + name + " color scheme?",
                       ["&Yes", "&No"], function (choice) {
            if (choice !== 0)
                return
            if (settings.text("Current", "ColorScheme", "").toLowerCase() === name.toLowerCase())
                settings.store("Current", "ColorScheme", "")
            settings.remove("ColorSchemes", name)
            var next = index + 1 < names.length ? names[index + 1] : names[index - 1]
            refreshSchemes(next)
            chooseScheme(schemeCombo.currentIndex)
        })
    }

    title: "Color"
    clientWidth: expanded ? Theme.dluX(300) : Theme.dluX(146)
    clientHeight: Theme.dluY(194)
    focusChain: [schemeCombo, saveButton, removeButton, paletteButton, okButton, cancelButton, helpButton,
                 elementCombo, basicGrid, customGrid, defineButton]
    initialFocus: schemeCombo
    onAccepted: {
        var list = []
        for (var i = 0; i < Theme.colorNames.length; ++i) {
            for (var e = 0; e < elements.length; ++e) {
                if (elements[e][1] === Theme.colorNames[i][1])
                    list.push(working[e])
            }
        }
        Theme.setColors(list, true)
        var name = schemeCombo.currentIndex >= 0 ? names[schemeCombo.currentIndex] : ""
        settings.store("Current", "ColorScheme", name !== "" && same(parse(schemeText(name)), working) ? name : "")
        if (customChanged) {
            for (var c = 0; c < 16; ++c)
                settings.store("CustomColors", "Color" + String.fromCharCode(65 + c), toBgr(customColors[c]))
        }
        selector.close()
        close()
    }
    onRejected: {
        selector.close()
        close()
    }

    MessageDialog { id: messageBox }
    ColorSelector {
        id: selector
        onAddColor: (value) => dialog.addCustom(value)
    }

    // Save Scheme.
    DialogWindow {
        id: saveDialog

        function show() {
            nameField.text = schemeCombo.currentIndex >= 0 ? dialog.names[schemeCombo.currentIndex] : ""
            open()
            nameField.selectAll()
        }
        function complain(message) {
            messageBox.ask("Control Panel", message, ["OK"], function () { nameField.forceActiveFocus() })
        }

        title: "Save Scheme"
        clientWidth: Theme.dluX(144)
        clientHeight: Theme.dluY(74)
        focusChain: [nameField, saveOk, saveCancel, saveHelp]
        initialFocus: nameField
        onAccepted: {
            var name = nameField.text.trim()
            if (name === "" && nameField.text === "")
                return
            if (name.indexOf("=") >= 0)
                return complain("The scheme name cannot include an equal sign (=).")
            if (name.indexOf("[") >= 0 || name.indexOf("]") >= 0)
                return complain("The scheme name cannot include left or right brackets ([ ]).")
            if (name === "")
                return complain("The scheme name cannot be blank.")
            if (name.toLowerCase() === dialog.defaultName.toLowerCase())
                return complain("You cannot change the Windows Default color scheme.\n\n"
                                + "Specify a new name for the color scheme.")
            close()
            dialog.saveScheme(name)
        }
        onRejected: close()

        Label {
            x: Math.round((saveDialog.clientWidth - width) / 2); y: Theme.dluY(5)
            width: implicitWidth; height: implicitHeight
            text: "Save this color scheme as"
        }
        EditField {
            id: nameField
            x: Theme.dluX(10); y: Theme.dluY(34); width: Theme.dluX(124); height: Theme.dluY(14)
            maximumLength: 32
        }
        PushButton {
            id: saveOk
            x: Theme.dluX(13); y: Theme.dluY(55); width: Theme.dluX(32); height: Theme.dluY(14)
            text: "OK"
            enabled: nameField.text !== ""
            isDefault: !saveDialog.buttonFocused
            onClicked: saveDialog.accepted()
        }
        PushButton {
            id: saveCancel
            x: Theme.dluX(53); y: Theme.dluY(55); width: Theme.dluX(32); height: Theme.dluY(14)
            text: "Cancel"
            onClicked: saveDialog.rejected()
        }
        PushButton {
            id: saveHelp
            x: Theme.dluX(93); y: Theme.dluY(55); width: Theme.dluX(32); height: Theme.dluY(14)
            text: "&Help"
            enabled: false
        }
    }

    GroupBox {
        x: Theme.dluX(4); y: Theme.dluY(2); width: Theme.dluX(138); height: Theme.dluY(44)
        text: "Color &Schemes"
    }
    ComboBox {
        id: schemeCombo
        x: Theme.dluX(6); y: Theme.dluY(14); width: Theme.dluX(134)
        mnemonic: "s"
        onActivated: (index) => dialog.chooseScheme(index)
    }
    PushButton {
        id: saveButton
        x: Theme.dluX(6); y: Theme.dluY(30); width: Theme.dluX(64); height: Theme.dluY(14)
        text: "S&ave Scheme"
        enabled: dialog.expanded
        onClicked: saveDialog.show()
    }
    PushButton {
        id: removeButton
        x: Theme.dluX(76); y: Theme.dluY(30); width: Theme.dluX(64); height: Theme.dluY(14)
        text: "Re&move Scheme"
        enabled: schemeCombo.currentIndex > 0
        onClicked: dialog.removeScheme()
    }
    ColorSample {
        id: sample
        x: Theme.dluX(4); y: Theme.dluY(48); width: Theme.dluX(138); height: Theme.dluY(112)
        colors: dialog.working
        selecting: dialog.expanded
        onElementPicked: (picked) => dialog.setElement(picked)
        onReleased: dialog.matchBox()
    }
    PushButton {
        id: paletteButton
        x: Theme.dluX(4); y: Theme.dluY(162); width: Theme.dluX(138); height: Theme.dluY(14)
        text: "Color &Palette >>"
        enabled: !dialog.expanded
        onClicked: dialog.expand()
    }
    PushButton {
        id: okButton
        x: Theme.dluX(4); y: Theme.dluY(178); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "OK"
        isDefault: !dialog.buttonFocused
        onClicked: dialog.accepted()
    }
    PushButton {
        id: cancelButton
        x: Theme.dluX(53); y: Theme.dluY(178); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "Cancel"
        onClicked: dialog.rejected()
    }
    PushButton {
        id: helpButton
        x: Theme.dluX(102); y: Theme.dluY(178); width: Theme.dluX(40); height: Theme.dluY(14)
        text: "&Help"
        enabled: false
    }

    // The palette, shown once Color Palette has been chosen.
    Item {
        visible: dialog.expanded
        width: dialog.clientWidth
        height: dialog.clientHeight

        Label { x: Theme.dluX(154); y: Theme.dluY(2); width: implicitWidth; height: implicitHeight; text: "Screen &Element:" }
        Label { x: Theme.dluX(154); y: Theme.dluY(32); width: implicitWidth; height: implicitHeight; text: "&Basic Colors:" }
        Label { x: Theme.dluX(154); y: Theme.dluY(134); width: implicitWidth; height: implicitHeight; text: "&Custom Colors:" }
    }
    ComboBox {
        id: elementCombo
        visible: dialog.expanded
        x: Theme.dluX(154); y: Theme.dluY(12); width: Theme.dluX(114)
        mnemonic: "e"
        visibleRows: 6
        model: dialog.listOrder.map(function (index) { return dialog.elements[index][0] })
        currentIndex: 0
        onActivated: (index) => {
            dialog.element = dialog.listOrder[index]
            dialog.matchBox()
        }
    }
    ColorGrid {
        id: basicGrid
        visible: dialog.expanded
        x: Theme.dluX(154); y: Theme.dluY(42); width: Theme.dluX(140); height: Theme.dluY(86)
        mnemonic: "b"
        colors: dialog.basicColors
        first: 0
        selected: dialog.selectedBox
        boxWidth: Math.floor((width - 6) / 8)
        boxHeight: Math.floor((height - 6) / 6)
        onPicked: (index, load) => dialog.pick(index, load)
    }
    ColorGrid {
        id: customGrid
        visible: dialog.expanded
        x: Theme.dluX(154); y: Theme.dluY(144); width: Theme.dluX(140); height: Theme.dluY(28)
        mnemonic: "c"
        colors: dialog.customColors
        first: 48
        selected: dialog.selectedBox
        boxWidth: basicGrid.boxWidth
        boxHeight: basicGrid.boxHeight
        onFocusBoxChanged: dialog.customSlot = focusBox
        onPicked: (index, load) => dialog.pick(48 + index, load)
    }
    PushButton {
        id: defineButton
        visible: dialog.expanded
        x: Theme.dluX(154); y: Theme.dluY(178); width: Theme.dluX(140); height: Theme.dluY(14)
        text: "&Define Custom Colors..."
        enabled: !selector.isOpen
        onClicked: {
            selector.place = dialog.frameItem.mapToItem(dialog, dialog.frameItem.leftInset, dialog.frameItem.topInset)
            selector.show(Qt.color(dialog.working[dialog.element]))
        }
    }
}
