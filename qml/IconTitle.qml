import QtQuick

// Caption under an icon: wrapped, centred, and highlighted when selected.
// The item's x position is its horizontal centre line.
Item {
    id: title

    property string text: ""
    property bool selected: false
    property color background: "transparent"
    property color color: Theme.windowText
    property int maximumWidth: Theme.iconSpacingX - 4

    width: Math.ceil(glyphs.contentWidth) + 4
    height: Math.ceil(glyphs.contentHeight) + 2

    Rectangle {
        anchors.fill: parent
        color: title.selected ? Theme.activeCaption : title.background
    }
    Text {
        id: glyphs
        x: 2 - Math.round((width - contentWidth) / 2)
        y: 1
        width: Config.iconTitleWrap ? Math.min(Math.ceil(implicitWidth), title.maximumWidth) : Math.ceil(implicitWidth)
        text: title.text
        font: Theme.sansFont
        color: title.selected ? Theme.captionText : title.color
        wrapMode: Config.iconTitleWrap ? Text.Wrap : Text.NoWrap
        horizontalAlignment: Text.AlignHCenter
        renderType: Text.NativeRendering
        textFormat: Text.PlainText
    }
}
