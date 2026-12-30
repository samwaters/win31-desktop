import QtQuick

// Text in one of the theme fonts. A single "&" marks the mnemonic, which is
// underlined. With `bold`, the sans font is emboldened by drawing it twice.
Item {
    id: label

    property string text: ""
    property bool bold: true
    property font font: bold ? Theme.dialogFont : Theme.sansFont
    property color color: Theme.windowText
    property bool mnemonics: true
    property bool showMnemonic: true
    property int wrapWidth: 0
    property int horizontalAlignment: Text.AlignLeft

    readonly property int markerIndex: mnemonics ? text.indexOf("&") : -1
    readonly property bool hasMnemonic: markerIndex >= 0 && markerIndex + 1 < text.length
    readonly property string plainText: hasMnemonic ? text.slice(0, markerIndex) + text.slice(markerIndex + 1) : text
    readonly property string mnemonic: hasMnemonic ? text.charAt(markerIndex + 1).toLowerCase() : ""
    readonly property bool smear: bold && Theme.pixelFonts
    readonly property alias baselineOffset: glyphs.baselineOffset
    readonly property alias lineCount: glyphs.lineCount

    implicitWidth: Math.ceil(glyphs.implicitWidth) + (smear ? 1 : 0)
    implicitHeight: Math.ceil(glyphs.implicitHeight)

    Text {
        id: glyphs
        width: label.wrapWidth > 0 ? label.wrapWidth : undefined
        text: label.plainText
        font: label.font
        color: label.color
        wrapMode: label.wrapWidth > 0 ? Text.WordWrap : Text.NoWrap
        horizontalAlignment: label.horizontalAlignment
        renderType: Text.NativeRendering
        textFormat: Text.PlainText
    }
    Text {
        visible: label.smear
        x: 1
        width: glyphs.width
        text: label.plainText
        font: label.font
        color: label.color
        wrapMode: glyphs.wrapMode
        horizontalAlignment: label.horizontalAlignment
        renderType: Text.NativeRendering
        textFormat: Text.PlainText
    }

    FontMetrics { id: metrics; font: label.font }
    Rectangle {
        visible: label.showMnemonic && label.hasMnemonic && label.wrapWidth === 0
        x: Math.round(metrics.advanceWidth(label.plainText.slice(0, label.markerIndex)))
        y: glyphs.baselineOffset + 1
        width: Math.round(metrics.advanceWidth(label.plainText.charAt(Math.max(0, label.markerIndex))))
        height: 1
        color: label.color
    }
}
