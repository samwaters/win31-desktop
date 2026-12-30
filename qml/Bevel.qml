import QtQuick

// Raised button face: one pixel of highlight on the top and left, two pixels
// of shadow on the bottom and right. Pressed, it shows a single shadow line on
// the top and left instead.
Item {
    id: bevel

    property bool pressed: false
    property color face: Theme.buttonFace

    Rectangle { anchors.fill: parent; color: bevel.face }

    Item {
        anchors.fill: parent
        visible: !bevel.pressed
        Rectangle { width: parent.width - 1; height: 1; color: Theme.buttonHighlight }
        Rectangle { width: 1; height: parent.height - 1; color: Theme.buttonHighlight }
        Rectangle { x: parent.width - 1; width: 1; height: parent.height; color: Theme.buttonShadow }
        Rectangle { x: parent.width - 2; y: 1; width: 1; height: parent.height - 1; color: Theme.buttonShadow }
        Rectangle { y: parent.height - 1; width: parent.width; height: 1; color: Theme.buttonShadow }
        Rectangle { x: 1; y: parent.height - 2; width: parent.width - 1; height: 1; color: Theme.buttonShadow }
    }

    Item {
        anchors.fill: parent
        visible: bevel.pressed
        Rectangle { width: parent.width; height: 1; color: Theme.buttonShadow }
        Rectangle { width: 1; height: parent.height; color: Theme.buttonShadow }
    }
}
