pragma Singleton
import QtQuick

// Colours, metrics and fonts for the Windows 3.1 look. Values are the VGA
// defaults: 1-pixel lines, a 3-pixel sizing border, 18-pixel caption buttons.
QtObject {
    id: theme

    // Default colour scheme.
    readonly property color scrollbar: "#c0c0c0"
    readonly property color desktop: "#c0c0c0"
    readonly property color activeCaption: "#000080"
    readonly property color inactiveCaption: "#ffffff"
    readonly property color menu: "#ffffff"
    readonly property color window: "#ffffff"
    readonly property color windowFrame: "#000000"
    readonly property color menuText: "#000000"
    readonly property color windowText: "#000000"
    readonly property color captionText: "#ffffff"
    readonly property color inactiveCaptionText: "#000000"
    readonly property color activeBorder: "#c0c0c0"
    readonly property color inactiveBorder: "#c0c0c0"
    readonly property color appWorkspace: "#ffffff"
    readonly property color highlight: "#000080"
    readonly property color highlightText: "#ffffff"
    readonly property color buttonFace: "#c0c0c0"
    readonly property color buttonShadow: "#808080"
    readonly property color buttonHighlight: "#ffffff"
    readonly property color buttonText: "#000000"
    readonly property color grayText: "#c0c0c0"

    // Metrics.
    readonly property int border: 1
    readonly property int sizeBorder: 4        // outer line plus three border pixels
    readonly property int dialogFrame: 4       // band between a dialog's outer line and its caption
    readonly property int captionButton: 18
    readonly property int captionHeight: 20    // frame line + 18 + closing line
    readonly property int menuHeight: 18
    readonly property int scrollBarSize: 17
    readonly property int iconSize: 32
    readonly property int iconSpacingX: 75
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
