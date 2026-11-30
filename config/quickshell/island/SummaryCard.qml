import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Item {
    id: summaryRoot
    anchors.fill: parent

    readonly property var stopped: AgentBridge.lastStoppedSession
    readonly property var payload: stopped ? (stopped.payload || {}) : {}
    readonly property string summaryText: stopped ? (stopped.summary_preview || payload.summary || payload.message || "Tarea completada.") : "Sesión finalizada."

    Process {
        id: focusProc
    }

    function focusTerminal() {
        let pid = stopped ? stopped.terminal_pid : 0
        if (pid > 0) {
            focusProc.command = ["hyprctl", "dispatch", "focuswindow", "pid:" + pid]
        } else {
            focusProc.command = ["hyprctl", "dispatch", "focuswindow", "class:^(kitty)$"]
        }
        focusProc.running = true
        AgentBridge.dismissSummary()
    }

    Row {
        anchors.fill: parent
        anchors.margins: 4
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        Rectangle {
            width: 24
            height: 24
            radius: 0
            color: Theme.surfaceSubtle
            border.color: Theme.accent
            border.width: 1
            anchors.verticalCenter: parent.verticalCenter

            Companion {
                anchors.centerIn: parent
                width: 20
                height: 20
            }
        }

        Column {
            width: parent.width - 24 - 8 - sumActionsRow.width - 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            clip: true

            Row {
                width: parent.width
                spacing: 6

                Rectangle {
                    width: 5
                    height: 5
                    radius: 0
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: stopped ? (stopped.project_name || "POM-2") : "AGENTE"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.text
                }

                Text {
                    text: "·"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.muted
                }

                Text {
                    text: "Turno finalizado"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.accent
                }
            }

            Text {
                width: parent.width
                text: summaryRoot.summaryText
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSm
                color: Theme.muted
                elide: Text.ElideRight
            }
        }

        Row {
            id: sumActionsRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            // [ Terminal ]
            Rectangle {
                width: 76
                height: 20
                radius: 0
                color: termM.containsMouse ? Theme.surface : Theme.surfaceSubtle
                border.color: termM.containsMouse ? Theme.accent : Theme.separator
                border.width: 1

                Row {
                    anchors.centerIn: parent
                    spacing: 3
                    Text { text: "󰞷"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.accent }
                    Text {
                        text: "TERMINAL"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: termM.containsMouse ? Theme.accent : Theme.text
                    }
                }

                MouseArea {
                    id: termM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: summaryRoot.focusTerminal()
                }
            }

            // [ OK / Dismiss ]
            Rectangle {
                width: 54
                height: 20
                radius: 0
                color: okM.containsMouse ? Theme.accent : Theme.surface
                border.color: Theme.accent
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: "OK"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: okM.containsMouse ? Theme.bg : Theme.accent
                }

                MouseArea {
                    id: okM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AgentBridge.dismissSummary()
                }
            }
        }
    }
}
