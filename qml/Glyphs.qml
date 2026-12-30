pragma Singleton
import QtQuick

// Pixel art for the small system glyphs, as rows of characters for PixelGlyph.
// '#' is the foreground, 'W' the light fill and 's' the shadow.
QtObject {
    readonly property var arrowUp: [
        "   #   ",
        "  ###  ",
        " ##### ",
        "#######"
    ]
    readonly property var arrowDown: [
        "#######",
        " ##### ",
        "  ###  ",
        "   #   "
    ]
    readonly property var restore: [
        "   #   ",
        "  ###  ",
        " ##### ",
        "#######",
        "       ",
        "       ",
        "#######",
        " ##### ",
        "  ###  ",
        "   #   "
    ]

    // System-menu bars: the long one for top-level windows, the short one
    // for document (MDI child) windows.
    readonly property var systemMenu: [
        "############# ",
        "#WWWWWWWWWWW#s",
        "#############s",
        " sssssssssssss"
    ]
    readonly property var systemMenuChild: [
        "####### ",
        "#WWWWW#s",
        "#######s",
        " sssssss"
    ]

    readonly property var scrollUp: [
        "   #   ",
        "  ###  ",
        " ##### ",
        "#######",
        "  ###  ",
        "  ###  ",
        "  ###  "
    ]
    readonly property var scrollDown: [
        "  ###  ",
        "  ###  ",
        "  ###  ",
        "#######",
        " ##### ",
        "  ###  ",
        "   #   "
    ]
    readonly property var scrollLeft: [
        "   #   ",
        "  ##   ",
        " ######",
        "#######",
        " ######",
        "  ##   ",
        "   #   "
    ]
    readonly property var scrollRight: [
        "   #   ",
        "   ##  ",
        "###### ",
        "#######",
        "###### ",
        "   ##  ",
        "   #   "
    ]

    readonly property var checkBox: boxRows(false, false)
    readonly property var checkBoxChecked: boxRows(true, false)
    readonly property var checkBoxPressed: boxRows(false, true)
    readonly property var checkBoxCheckedPressed: boxRows(true, true)

    readonly property var radio: [
        "     ###     ",
        "   ##WWW##   ",
        "  #WWWWWWW#  ",
        " #WWWWWWWWW# ",
        " #WWWWWWWWW# ",
        "#WWWWWWWWWWW#",
        "#WWWWWWWWWWW#",
        "#WWWWWWWWWWW#",
        " #WWWWWWWWW# ",
        " #WWWWWWWWW# ",
        "  #WWWWWWW#  ",
        "   ##WWW##   ",
        "     ###     "
    ]
    readonly property var radioPressed: [
        "     ###     ",
        "   #######   ",
        "  ###WWW###  ",
        " ###WWWWW### ",
        " ##WWWWWWW## ",
        "##WWWWWWWWW##",
        "##WWWWWWWWW##",
        "##WWWWWWWWW##",
        " ##WWWWWWW## ",
        " ###WWWWW### ",
        "  ###WWW###  ",
        "   #######   ",
        "     ###     "
    ]
    readonly property var radioDot: [
        "  ###  ",
        " ##### ",
        "#######",
        "#######",
        "#######",
        " ##### ",
        "  ###  "
    ]

    readonly property var menuCheck: [
        "       #",
        "       #",
        "      ##",
        "      # ",
        "     ## ",
        "##   #  ",
        " ## ##  ",
        "  # #   ",
        "  ###   ",
        "   #    "
    ]

    // A 13x13 check box: a one-pixel frame (two when pressed) and, when
    // checked, a cross running corner to corner.
    function boxRows(checked, pressed) {
        var size = 13
        var rows = []
        for (var y = 0; y < size; ++y) {
            var row = ""
            for (var x = 0; x < size; ++x) {
                var edge = Math.min(x, y, size - 1 - x, size - 1 - y)
                var frame = edge === 0 || (pressed && edge === 1)
                var cross = checked && (x === y || x === size - 1 - y)
                row += (frame || cross) ? "#" : "W"
            }
            rows.push(row)
        }
        return rows
    }
}
