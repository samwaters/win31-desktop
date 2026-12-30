import QtQuick

// 32x32 icon: an image when a source is given, otherwise a built-in drawing.
Item {
    id: icon

    property string source: ""
    property string kind: "program"

    width: Theme.iconSize
    height: Theme.iconSize

    Image {
        anchors.fill: parent
        visible: icon.source !== ""
        source: icon.source
        sourceSize: Qt.size(Theme.iconSize, Theme.iconSize)
        smooth: false
        cache: true
    }
    Loader {
        active: icon.source === ""
        sourceComponent: ProgramIcon { kind: icon.kind }
    }
}
