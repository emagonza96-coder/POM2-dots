import QtQuick
import ".."

Rectangle {
    id: cardRoot
    radius: 0
    color: Theme.surfaceSubtle
    border.color: Theme.separator
    border.width: 1

    property color cornerColor: Theme.accent
    property int cornerSize: 4
    property bool showCorners: true

    // Esquinas tácticas iluminadas POM-2 (estilo HUD militar)
    Rectangle {
        visible: cardRoot.showCorners
        width: cardRoot.cornerSize; height: 1
        color: cardRoot.cornerColor
        anchors.top: parent.top; anchors.left: parent.left
    }
    Rectangle {
        visible: cardRoot.showCorners
        width: 1; height: cardRoot.cornerSize
        color: cardRoot.cornerColor
        anchors.top: parent.top; anchors.left: parent.left
    }

    Rectangle {
        visible: cardRoot.showCorners
        width: cardRoot.cornerSize; height: 1
        color: cardRoot.cornerColor
        anchors.top: parent.top; anchors.right: parent.right
    }
    Rectangle {
        visible: cardRoot.showCorners
        width: 1; height: cardRoot.cornerSize
        color: cardRoot.cornerColor
        anchors.top: parent.top; anchors.right: parent.right
    }

    Rectangle {
        visible: cardRoot.showCorners
        width: cardRoot.cornerSize; height: 1
        color: cardRoot.cornerColor
        anchors.bottom: parent.bottom; anchors.left: parent.left
    }
    Rectangle {
        visible: cardRoot.showCorners
        width: 1; height: cardRoot.cornerSize
        color: cardRoot.cornerColor
        anchors.bottom: parent.bottom; anchors.left: parent.left
    }

    Rectangle {
        visible: cardRoot.showCorners
        width: cardRoot.cornerSize; height: 1
        color: cardRoot.cornerColor
        anchors.bottom: parent.bottom; anchors.right: parent.right
    }
    Rectangle {
        visible: cardRoot.showCorners
        width: 1; height: cardRoot.cornerSize
        color: cardRoot.cornerColor
        anchors.bottom: parent.bottom; anchors.right: parent.right
    }
}

