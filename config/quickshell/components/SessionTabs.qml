import QtQuick
import Quickshell
import ".."

Item {
    id: sessionTabsRoot
    height: 22
    implicitHeight: 22
    width: parent ? parent.width : 280

    readonly property var requests: AgentBridge.pendingRequests
    visible: requests.length > 1

    Row {
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: sessionTabsRoot.requests

            Rectangle {
                required property var modelData
                required property int index

                width: tabRow.implicitWidth + 12
                height: 20
                radius: 4
                color: index === 0 ? "#112213" : "#0a140c"
                border.color: index === 0 ? Theme.accent : Theme.separator
                border.width: 1

                Row {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: index === 0 ? Theme.amber : Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: modelData.projectName || ("Session " + (index + 1))
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: index === 0
                        color: index === 0 ? Theme.text : Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (index > 0) {
                            AgentBridge.rotateRequest(index)
                        }
                    }
                }
            }
        }
    }
}

