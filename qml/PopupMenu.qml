import QtQuick
import Win31DE

// Drop-down menu body. Items are objects with `label` (with an optional "&"
// mnemonic), `action`, and optionally `shortcut`, `checked`, `enabled` and
// `separator`.
Item {
    id: popup

    property var items: []
    property int current: -1
    signal triggered(string action)

    readonly property int rowHeight: Theme.systemCharHeight + 2
    readonly property int separatorHeight: Math.floor(Theme.menuHeight / 2)
    readonly property int checkColumn: 15
    readonly property int labelWidth: widest("label")
    readonly property int shortcutWidth: widest("shortcut")
    readonly property int shortcutX: checkColumn + labelWidth + 2 * Theme.systemCharWidth
    readonly property int innerWidth: checkColumn + labelWidth
                                      + (shortcutWidth > 0 ? 2 * Theme.systemCharWidth + shortcutWidth : 0)
                                      + 2 * Theme.systemCharWidth

    function plain(text) { return String(text || "").replace("&", "") }
    function widest(key) {
        var best = 0
        for (var i = 0; i < items.length; ++i) {
            var value = items[i][key]
            if (value)
                best = Math.max(best, Math.ceil(Theme.systemMetrics.advanceWidth(plain(value))))
        }
        return best
    }
    function selectable(index) {
        return index >= 0 && index < items.length && !items[index].separator
    }
    function isEnabled(index) {
        return selectable(index) && items[index].enabled !== false
    }
    function selectFirst() {
        current = -1
        move(1)
    }
    function move(direction) {
        var candidate = current
        for (var attempt = 0; attempt < items.length; ++attempt) {
            candidate = (candidate + direction + items.length) % items.length
            if (selectable(candidate)) {
                current = candidate
                return
            }
        }
    }
    function activateCurrent() {
        if (isEnabled(current))
            triggered(items[current].action)
    }
    // Carries out the first enabled item with this mnemonic. Returns "done",
    // "disabled" when only unavailable items have it, or "" for no match.
    function activateMnemonic(letter) {
        var result = ""
        for (var i = 0; i < items.length; ++i) {
            var label = String(items[i].label || "")
            var marker = label.indexOf("&")
            if (marker < 0 || label.charAt(marker + 1).toLowerCase() !== letter)
                continue
            if (isEnabled(i)) {
                current = i
                activateCurrent()
                return "done"
            }
            result = "disabled"
        }
        return result
    }

    readonly property int contentHeight: {
        var total = 0
        for (var i = 0; i < items.length; ++i)
            total += items[i].separator ? separatorHeight : rowHeight
        return total
    }

    width: innerWidth + 2
    height: contentHeight + 2

    Rectangle {
        anchors.fill: parent
        color: Theme.menu
        border.color: Theme.windowFrame
        border.width: 1
    }

    Column {
        id: column
        x: 1
        y: 1

        Repeater {
            model: popup.items

            Item {
                id: row
                required property int index
                required property var modelData
                readonly property bool separator: modelData.separator === true
                readonly property bool highlighted: index === popup.current && !separator
                readonly property color textColor: modelData.enabled === false ? Theme.grayText
                                                 : highlighted ? Theme.highlightText : Theme.menuText

                width: popup.innerWidth
                height: separator ? popup.separatorHeight : popup.rowHeight

                Rectangle { anchors.fill: parent; visible: row.highlighted; color: Theme.highlight }
                Rectangle {
                    visible: row.separator
                    y: Math.floor(parent.height / 2)
                    width: parent.width
                    height: 1
                    color: Theme.menuText
                }
                PixelGlyph {
                    visible: row.modelData.checked === true
                    x: 3
                    y: 4
                    width: implicitWidth
                    height: implicitHeight
                    rows: Glyphs.menuCheck
                    colors: ({ "#": row.textColor })
                }
                Label {
                    visible: !row.separator
                    x: popup.checkColumn
                    width: implicitWidth
                    height: implicitHeight
                    text: row.modelData.label || ""
                    font: Theme.systemFont
                    bold: false
                    color: row.textColor
                }
                Label {
                    visible: !row.separator && !!row.modelData.shortcut
                    x: popup.shortcutX
                    width: implicitWidth
                    height: implicitHeight
                    text: row.modelData.shortcut || ""
                    font: Theme.systemFont
                    bold: false
                    mnemonics: false
                    color: row.textColor
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !row.separator
                    onPositionChanged: popup.current = row.index
                    onEntered: popup.current = row.index
                    onClicked: {
                        popup.current = row.index
                        popup.activateCurrent()
                    }
                }
            }
        }
    }
}
