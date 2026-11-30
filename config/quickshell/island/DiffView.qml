import QtQuick
import Quickshell
import ".."

Item {
    id: diffRoot
    anchors.fill: parent

    property string diffText: ""
    property string filePath: ""
    signal closeRequested()

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        border.color: Theme.border
        border.width: 1
        radius: 0
        clip: true

        Column {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6

            // Barra de título del diff
            Row {
                width: parent.width
                height: 20
                spacing: 8

                Text {
                    text: "DIFF // " + (diffRoot.filePath || "patch")
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.accent
                    elide: Text.ElideMiddle
                    width: parent.width - 40
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    width: 32
                    height: 18
                    radius: 0
                    color: closeMouse.containsMouse ? "#221313" : Theme.surface
                    border.color: closeMouse.containsMouse ? Theme.danger : Theme.separator
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: "ESC"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: closeMouse.containsMouse ? Theme.danger : Theme.muted
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: diffRoot.closeRequested()
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.separator
            }

            // Vista desplazable del diff
            Flickable {
                width: parent.width
                height: parent.height - 30
                contentWidth: diffCol.width
                contentHeight: diffCol.height
                clip: true

                Column {
                    id: diffCol
                    width: diffRoot.width - 24
                    spacing: 2

                    Repeater {
                        model: diffRoot.diffText.split("\n")
                        Text {
                            required property string modelData
                            text: modelData
                            font.family: Theme.font
                            font.pixelSize: 9
                            color: {
                                if (modelData.startsWith("+")) return Theme.accent
                                if (modelData.startsWith("-")) return Theme.danger
                                if (modelData.startsWith("@@")) return Theme.amber
                                return Theme.muted
                            }
                        }
                    }
                }
            }
        }
    }
}
