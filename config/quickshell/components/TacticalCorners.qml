import QtQuick
import ".."

Item {
    id: cornersRoot
    anchors.fill: parent
    property color cornerColor: Theme.border
    property int cornerLength: 5
    property int thickness: 1

    Rectangle { width: cornersRoot.cornerLength; height: cornersRoot.thickness; color: cornersRoot.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
    Rectangle { width: cornersRoot.thickness; height: cornersRoot.cornerLength; color: cornersRoot.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
    Rectangle { width: cornersRoot.cornerLength; height: cornersRoot.thickness; color: cornersRoot.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
    Rectangle { width: cornersRoot.thickness; height: cornersRoot.cornerLength; color: cornersRoot.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
    Rectangle { width: cornersRoot.cornerLength; height: cornersRoot.thickness; color: cornersRoot.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
    Rectangle { width: cornersRoot.thickness; height: cornersRoot.cornerLength; color: cornersRoot.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
    Rectangle { width: cornersRoot.cornerLength; height: cornersRoot.thickness; color: cornersRoot.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }
    Rectangle { width: cornersRoot.thickness; height: cornersRoot.cornerLength; color: cornersRoot.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }
}
