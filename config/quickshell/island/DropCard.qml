import QtQuick
import Quickshell
import ".."

Item {
    id: dropCardRoot
    anchors.fill: parent

    readonly property var dropped: AgentBridge.droppedFile
    readonly property string filePath: dropped ? (dropped.path || String(dropped)) : ""
    readonly property string fileName: filePath ? filePath.split("/").pop() : "archivo"
    readonly property bool isImage: filePath.endsWith(".png") || filePath.endsWith(".jpg") || filePath.endsWith(".jpeg")

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Header
        Item {
            width: parent.width
            height: 18

            Row {
                anchors.left: parent.left
                anchors.right: cancelBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Rectangle {
                    width: 7; height: 7; radius: 4
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "CONTEXT // INGEST BOX"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: dropCardRoot.fileName
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.text
                    elide: Text.ElideMiddle
                    width: Math.max(60, parent.width - 180)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Rectangle {
                id: cancelBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 54
                height: 18
                radius: 0
                color: "transparent"
                border.color: Theme.separator
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: "CANCEL"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.muted
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AgentBridge.droppedFile = null
                }
            }
        }

        // Preview Area (§10.3)
        Rectangle {
            width: parent.width
            height: 52
            radius: 0
            color: "#0a140b"
            border.color: Theme.border
            border.width: 1

            Row {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 10

                // Miniatura si es imagen
                Rectangle {
                    width: 40
                    height: 40
                    radius: 0
                    color: "#040805"
                    border.color: Theme.separator
                    border.width: 1
                    visible: dropCardRoot.isImage

                    Image {
                        anchors.fill: parent
                        source: dropCardRoot.isImage ? ("file://" + dropCardRoot.filePath) : ""
                        fillMode: Image.PreserveAspectCrop
                    }
                }

                // Icono si es texto/código
                Rectangle {
                    width: 40
                    height: 40
                    radius: 0
                    color: "#040805"
                    border.color: Theme.separator
                    border.width: 1
                    visible: !dropCardRoot.isImage

                    Text {
                        anchors.centerIn: parent
                        text: "󰈙"
                        font.family: Theme.font
                        font.pixelSize: 20
                        color: Theme.accent
                    }
                }

                Column {
                    width: parent.width - 56
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: dropCardRoot.fileName
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.text
                        elide: Text.ElideRight
                    }

                    Text {
                        text: dropCardRoot.filePath
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        elide: Text.ElideMiddle
                        width: parent.width
                    }
                }
            }
        }

        // Input de prompt rápido (§10.3)
        Rectangle {
            width: parent.width
            height: 26
            radius: 0
            color: "#0e180f"
            border.color: promptInput.activeFocus ? Theme.accent : Theme.separator
            border.width: 1

            Row {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 6

                Text {
                    text: "›"
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.bold: true
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                TextInput {
                    id: promptInput
                    width: parent.width - 40
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.text
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    activeFocusOnTab: true

                    Text {
                        text: "Ask agent about this file... [⏎]"
                        font.family: Theme.font
                        font.pixelSize: 9
                        color: Theme.separator
                        visible: !promptInput.text && !promptInput.activeFocus
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    onAccepted: {
                        if (text.trim().length > 0) {
                            AgentBridge.sendDroppedQuery(dropCardRoot.filePath, text)
                            text = ""
                        }
                    }
                }

                Rectangle {
                    width: 20
                    height: 18
                    radius: 0
                    color: Theme.border
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: "⏎"
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.bg
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: promptInput.accepted()
                    }
                }
            }
        }
    }
}

