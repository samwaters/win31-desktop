pragma Singleton
import QtQuick
import Win31DE

// Colours, metrics and fonts for the Windows 3.1 look. Values are the VGA
// defaults: 1-pixel lines, a 3-pixel sizing border, 18-pixel caption buttons.
QtObject {
    id: theme

    // The colour scheme, in the order of the original system colours. Each
    // entry is the property here, its name in the settings file, and the
    // Windows Default value. Control Panel's Color item changes them.
    readonly property var colorNames: [
        ["scrollbar", "Scrollbar", "#c0c0c0"],
        ["desktop", "Background", "#c0c0c0"],
        ["activeCaption", "ActiveTitle", "#000080"],
        ["inactiveCaption", "InactiveTitle", "#ffffff"],
        ["menu", "Menu", "#ffffff"],
        ["window", "Window", "#ffffff"],
        ["windowFrame", "WindowFrame", "#000000"],
        ["menuText", "MenuText", "#000000"],
        ["windowText", "WindowText", "#000000"],
        ["captionText", "TitleText", "#ffffff"],
        ["activeBorder", "ActiveBorder", "#c0c0c0"],
        ["inactiveBorder", "InactiveBorder", "#c0c0c0"],
        ["appWorkspace", "AppWorkspace", "#ffffff"],
        ["highlight", "Hilight", "#000080"],
        ["highlightText", "HilightText", "#ffffff"],
        ["buttonFace", "ButtonFace", "#c0c0c0"],
        ["buttonShadow", "ButtonShadow", "#808080"],
        ["grayText", "GrayText", "#c0c0c0"],
        ["buttonText", "ButtonText", "#000000"],
        ["inactiveCaptionText", "InactiveTitleText", "#000000"],
        ["buttonHighlight", "ButtonHilight", "#ffffff"]
    ]
    property color scrollbar: settings.color("Scrollbar", "#c0c0c0")
    property color desktop: settings.color("Background", "#c0c0c0")
    property color activeCaption: settings.color("ActiveTitle", "#000080")
    property color inactiveCaption: settings.color("InactiveTitle", "#ffffff")
    property color menu: settings.color("Menu", "#ffffff")
    property color window: settings.color("Window", "#ffffff")
    property color windowFrame: settings.color("WindowFrame", "#000000")
    property color menuText: settings.color("MenuText", "#000000")
    property color windowText: settings.color("WindowText", "#000000")
    property color captionText: settings.color("TitleText", "#ffffff")
    property color activeBorder: settings.color("ActiveBorder", "#c0c0c0")
    property color inactiveBorder: settings.color("InactiveBorder", "#c0c0c0")
    property color appWorkspace: settings.color("AppWorkspace", "#ffffff")
    property color highlight: settings.color("Hilight", "#000080")
    property color highlightText: settings.color("HilightText", "#ffffff")
    property color buttonFace: settings.color("ButtonFace", "#c0c0c0")
    property color buttonShadow: settings.color("ButtonShadow", "#808080")
    property color grayText: settings.color("GrayText", "#c0c0c0")
    property color buttonText: settings.color("ButtonText", "#000000")
    property color inactiveCaptionText: settings.color("InactiveTitleText", "#000000")
    property color buttonHighlight: settings.color("ButtonHilight", "#ffffff")

    // Colours as an array in the order of colorNames, and back again.
    function colors() {
        return colorNames.map(function (entry) { return String(theme[entry[0]]) })
    }
    function setColors(list, save) {
        for (var i = 0; i < colorNames.length && i < list.length; ++i) {
            theme[colorNames[i][0]] = list[i]
            if (save)
                settings.storeColor(colorNames[i][1], theme[colorNames[i][0]])
        }
    }

    // Metrics.
    readonly property int border: 1
    readonly property int sizeBorder: 1 + Config.borderWidth   // outer line plus the border pixels
    readonly property int dialogFrame: 4       // band between a dialog's outer line and its caption
    readonly property int captionButton: 18
    readonly property int captionHeight: 20    // frame line + 18 + closing line
    readonly property int menuHeight: 18
    readonly property int scrollBarSize: 17
    readonly property int iconSize: 32
    readonly property int iconSpacingX: Config.iconSpacing
    readonly property int iconSpacingY: 72

    // Fonts. `fontInfo` is provided by the compositor and names either the
    // bundled bitmap fonts or an outline fallback.
    readonly property bool pixelFonts: fontInfo.pixelFonts
    readonly property font systemFont: Qt.font({
        family: fontInfo.systemFamily,
        pixelSize: fontInfo.systemPixelSize,
        bold: fontInfo.systemBold,
        kerning: false,
        styleStrategy: Font.NoAntialias,
        hintingPreference: Font.PreferFullHinting
    })
    readonly property font sansFont: Qt.font({
        family: fontInfo.sansFamily,
        pixelSize: fontInfo.sansPixelSize,
        kerning: false,
        styleStrategy: Font.NoAntialias,
        hintingPreference: Font.PreferFullHinting
    })
    // Dialog text is the sans font emboldened the way the original did it:
    // each glyph one pixel wider and drawn twice, one pixel apart. BoldText
    // and EditField do the second pass; this font carries the extra advance.
    readonly property font dialogFont: Qt.font({
        family: fontInfo.sansFamily,
        pixelSize: fontInfo.sansPixelSize,
        bold: !fontInfo.pixelFonts,
        letterSpacing: fontInfo.pixelFonts ? 1 : 0,
        kerning: false,
        styleStrategy: Font.NoAntialias,
        hintingPreference: Font.PreferFullHinting
    })

    readonly property FontMetrics systemMetrics: FontMetrics { font: theme.systemFont }
    readonly property FontMetrics sansMetrics: FontMetrics { font: theme.sansFont }
    readonly property FontMetrics dialogMetrics: FontMetrics { font: theme.dialogFont }
    // Average character width the way the original measured it: the mean
    // advance of the upper and lower case alphabet, rounded.
    readonly property string alphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
    readonly property int systemCharWidth: Math.max(1, Math.floor((systemMetrics.advanceWidth(alphabet) / 26 + 1) / 2))
    readonly property int systemCharHeight: Math.round(systemMetrics.height)

    // Dialog units, as used by the original dialog templates: a quarter of
    // the dialog font's average character width by an eighth of its height.
    readonly property real dialogBaseX: Math.floor((dialogMetrics.advanceWidth(alphabet) / 26 + 1) / 2)
    readonly property real dialogBaseY: dialogMetrics.height
    function dluX(units) { return Math.round(units * dialogBaseX / 4) }
    function dluY(units) { return Math.round(units * dialogBaseY / 8) }
}
