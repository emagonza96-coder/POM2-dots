import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Item {
    id: summaryRoot
    anchors.fill: parent

    readonly property var stopped: AgentBridge.lastStoppedSession
    readonly property var payload: stopped ? (stopped.payload || {}) : {}
    readonly property string summaryText: stopped ? (stopped.summary_preview || payload.summary || payload.message || "Tarea completada exitosamente sin incidencias.") : "Sesión finalizada."
    property bool expandedFull: false

    Process {
        id: focusProc
    }

    function focusTerminal() {
        let pid = stopped ? stopped.terminal_pid : 0
        if (pid > 0) {
            focusProc.command = ["hyprctl", "dispatch", "focuswindow", "pid:" + pid]
            focusProc.running = true
        } else {
            focusProc.command = ["hyprctl", "dispatch", "focuswindow", "class:kitty"]
            focusProc.running = true
        }
        AgentBridge.dismissSummary()
    }

    Row {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 12

        // Columna izquierda: Compañero procedural con salto al terminar (§6.5 & §7.4)
        Rectangle {
            width: 52
            height: parent.height
            color: "#0a180c"
            border.color: Theme.accent
            border.width: 1
            radius: 4

            Companion {
                anchors.centerIn: parent
                width: 44
                height: 44
            }
        }

        // Columna derecha: Resumen y botones de interacción
        Column {
            width: parent.width - 64
            height: parent.height
            spacing: 5

            Row {
                width: parent.width
                spacing: 8

                Rectangle {
                    width: 7
                    height: 7
                    radius: 4
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: stopped ? (stopped.project_name || "Agente POM-2") : "Sesión finalizada"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.text
                    elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "· completed"
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Mensaje o resumen del agente extraído del transcript (§9.1 - máx 2 líneas / 140 chars)
            Text {
                width: parent.width
                height: 30
                text: summaryRoot.summaryText
                font.family: Theme.font
                font.pixelSize: 9
                color: Theme.text
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            // Botones de acción (§9.1 & §9.2)
            Row {
                spacing: 6

                // Open terminal
                Rectangle {
                    width: 110
                    height: 22
                    radius: 4
                    color: termMouse.containsMouse ? "#142416" : Theme.surface
                    border.color: termMouse.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Text { text: "󰞷"; font.family: Theme.font; font.pixelSize: 9; color: Theme.accent }
                        Text {
                            text: "Open terminal"
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: true
                            color: termMouse.containsMouse ? Theme.accent : Theme.text
                        }
                    }

                    MouseArea {
                        id: termMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: summaryRoot.focusTerminal()
                    }
                }

                // Expand response (si hay markdown completo §9.1)
                Rectangle {
                    visible: summaryRoot.stopped && summaryRoot.stopped.full_markdown
                    width: 110
                    height: 22
                    radius: 4
                    color: expM.containsMouse ? "#142416" : Theme.surface
                    border.color: Theme.separator
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Expand response"
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: expM.containsMouse ? Theme.accent : Theme.muted
                    }

                    MouseArea {
                        id: expM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: summaryRoot.expandedFull = !summaryRoot.expandedFull
                    }
                }

                // OK
                Rectangle {
                    width: 50
                    height: 22
                    radius: 4
                    color: okMouse.containsMouse ? Theme.accent : Theme.surface
                    border.color: Theme.accent
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "OK"
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: true
                        color: okMouse.containsMouse ? Theme.bg : Theme.accent
                    }

                    MouseArea {
                        id: okMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AgentBridge.dismissSummary()
                    }
                }
            }
        }
    }
}
