import QtQuick
import Win31DE

// List box of strings with a vertical scroll bar when the rows overflow.
FocusScope {
    id: list

    property var model: []
    property int currentIndex: -1
    property bool bold: true
    property string mnemonic: ""
    // As with the original's tab stops: a tab in a row's text starts the
    // next column, at these distances from the left of the box.
    property var tabStops: []
    // Extended selection: a click selects one row, Ctrl+click adds or takes
    // away a row, Shift+click selects a run. `selection` holds the rows.
    property bool multiSelect: false
    property var selection: []
    property int anchor: -1
    readonly property int rowHeight: Math.round(Theme.dialogMetrics.height)
    readonly property int count: model ? model.length : 0
    // Like the original, the box shrinks to show only whole rows.
    readonly property int boxHeight: Math.max(1, Math.floor((height - 2) / rowHeight)) * rowHeight + 2
    signal activated(int index)
    signal selected(int index)
    // Not named "clicked": a dialog takes a control with that for a button.
    signal rowClicked(int index)

    function select(index) {
        if (count === 0)
            return
        currentIndex = Math.max(0, Math.min(count - 1, index))
        view.positionViewAtIndex(currentIndex, ListView.Contain)
        if (multiSelect) {
            anchor = currentIndex
            selection = [currentIndex]
        }
        selected(currentIndex)
    }
    function isSelected(index) {
        return multiSelect ? selection.indexOf(index) >= 0 : index === currentIndex
    }
    function selectRange(from, to) {
        var rows = []
        for (var i = Math.min(from, to); i <= Math.max(from, to); ++i)
            rows.push(i)
        selection = rows
    }
    function selectAll() {
        if (multiSelect && count > 0)
            selectRange(0, count - 1)
    }
    function clearSelection() {
        selection = []
        anchor = -1
    }
    // A press on a row, with the keys held at the time.
    function pressRow(index, modifiers) {
        if (!multiSelect || !(modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) {
            select(index)
            return
        }
        currentIndex = index
        if (modifiers & Qt.ShiftModifier) {
            selectRange(anchor >= 0 ? anchor : index, index)
        } else {
            var rows = selection.filter(function (row) { return row !== index })
            if (rows.length === selection.length)
                rows.push(index)
            rows.sort(function (a, b) { return a - b })
            selection = rows
            anchor = index
        }
        selected(index)
    }
    // An arrow key: moves the current row, extending the run with Shift.
    function moveTo(index, extend) {
        if (count === 0)
            return
        if (!multiSelect || !extend) {
            select(index)
            return
        }
        var from = anchor >= 0 ? anchor : Math.max(0, currentIndex)
        currentIndex = Math.max(0, Math.min(count - 1, index))
        view.positionViewAtIndex(currentIndex, ListView.Contain)
        selectRange(from, currentIndex)
        anchor = from
        selected(currentIndex)
    }

    implicitWidth: 120
    implicitHeight: 80

    Rectangle {
        width: parent.width
        height: list.boxHeight
        color: Theme.window
        border.color: Theme.windowFrame
        border.width: 1
    }

    ListView {
        id: view
        x: 1
        y: 1
        width: parent.width - 2 - (scroll.visible ? scroll.width - 1 : 0)
        height: list.boxHeight - 2
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: list.model

        delegate: Rectangle {
            id: row
            required property int index
            required property var modelData
            readonly property bool current: list.isSelected(index)

            width: view.width
            height: list.rowHeight
            color: current ? Theme.highlight : "transparent"

            DottedRect {
                anchors.fill: parent
                visible: row.index === list.currentIndex && list.activeFocus
                color: row.current ? Theme.highlightText : Theme.windowText
            }
            Repeater {
                model: String(row.modelData).split("\t")

                Item {
                    id: cell
                    required property int index
                    required property string modelData
                    readonly property int start: index > 0 ? (list.tabStops[index - 1] || 0) : 0
                    readonly property int end: index < list.tabStops.length ? list.tabStops[index] : row.width

                    x: 2 + start
                    width: Math.max(0, end - start - 4)
                    height: row.height
                    clip: true

                    Label {
                        width: implicitWidth
                        height: implicitHeight
                        text: cell.modelData
                        bold: list.bold
                        mnemonics: false
                        color: row.current ? Theme.highlightText : Theme.windowText
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                onPressed: (mouse) => {
                    list.forceActiveFocus()
                    list.pressRow(row.index, mouse.modifiers)
                }
                onClicked: list.rowClicked(row.index)
                onDoubleClicked: list.activated(row.index)
            }
        }
    }

    MouseArea {
        anchors.fill: view
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => scroll.scrollBy(wheel.angleDelta.y > 0 ? -3 * list.rowHeight : 3 * list.rowHeight)
    }

    ScrollBar {
        id: scroll
        flickable: view
        x: parent.width - width
        height: list.boxHeight
        step: list.rowHeight
        visible: scrollable
    }

    Keys.onUpPressed: (event) => moveTo(currentIndex - 1, event.modifiers & Qt.ShiftModifier)
    Keys.onDownPressed: (event) => moveTo(currentIndex + 1, event.modifiers & Qt.ShiftModifier)
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Home) { select(0); event.accepted = true }
        else if (event.key === Qt.Key_End) { select(count - 1); event.accepted = true }
        else if (event.key === Qt.Key_PageUp) { select(currentIndex - Math.floor(view.height / rowHeight)); event.accepted = true }
        else if (event.key === Qt.Key_PageDown) { select(currentIndex + Math.floor(view.height / rowHeight)); event.accepted = true }
        else if (event.text.length === 1 && event.text > " " && !(event.modifiers & Qt.AltModifier)) {
            var letter = event.text.toLowerCase()
            for (var step = 1; step <= count; ++step) {
                var candidate = (Math.max(0, currentIndex) + step) % count
                // As in the original, a letter also finds "[name]", a
                // directory in a file listing.
                var row = String(model[candidate]).toLowerCase()
                if (row.indexOf(letter) === 0 || row.indexOf("[" + letter) === 0) {
                    select(candidate)
                    break
                }
            }
            event.accepted = true
        }
    }
}
