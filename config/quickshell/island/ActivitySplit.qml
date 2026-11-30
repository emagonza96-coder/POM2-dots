import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../components"

Item {
    id: splitRoot
    anchors.fill: parent

    property bool showDiff: false

    property string gitBranch: "main"
    property int gitDirty: 0

    Process {
        id: gitStatusProc
        command: ["bash", "-c", "git rev-parse --abbrev-ref HEAD 2>/dev/null && git status --porcelain 2>/dev/null | wc -l"]
        stdout: StdioCollector {
            id: gitCollector
            onTextChanged: {
                let lines = gitCollector.text.trim().split("\n")
                if (lines.length > 0 && lines[0]) splitRoot.gitBranch = lines[0]
                if (lines.length > 1) splitRoot.gitDirty = parseInt(lines[1]) || 0
            }
        }
    }

    Timer {
        interval: 6000
        running: splitRoot.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!gitStatusProc.running) gitStatusProc.running = true
        }
    }

    Process {
        id: stopProc
    }

    function stopTurn() {
        if (AgentBridge.currentRequest !== null) {
            AgentBridge.deny(AgentBridge.currentRequest.requestId, "Turn stopped by user")
        } else {
            stopProc.command = ["bash", "-c", "python3 -c 'import json, os; p=\"/tmp/pom2-agent.json\"; d=json.load(open(p)) if os.path.exists(p) else {}; d[\"state\"]=\"idle\"; d[\"active\"]=False; json.dump(d, open(p,\"w\"))'"]
            stopProc.running = true
            AgentBridge.isAgentWorking = false
        }
    }

    Row {
        anchors.fill: parent
        anchors.margins: 4
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        // Telemetría del agente
        Column {
            width: parent.width - 248 - 8
            height: parent.height
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            // Fila 1: Ojo, Proyecto, Agente, Estado
            Row {
                width: parent.width
                spacing: 6

                Rectangle {
                    width: 16
                    height: 16
                    radius: 0
                    color: Theme.surfaceSubtle
                    border.color: Theme.separator
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Eye {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                    }
                }

                Text {
                    text: AgentBridge.currentProject || "POM-2"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.text
                    elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "·"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    height: 14
                    width: agBadge.implicitWidth + 8
                    radius: 0
                    color: Theme.surfaceSubtle
                    border.color: Theme.separator
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: agBadge
                        anchors.centerIn: parent
                        text: "[" + (AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "AGENT") + "]"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: AgentBridge.isAgentWorking ? Theme.accent : Theme.muted
                    }
                }

                Rectangle {
                    width: 5
                    height: 5
                    radius: 0
                    color: AgentBridge.isAgentWorking ? Theme.accent : Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: AgentBridge.isAgentWorking ? "ACTIVO" : "REPOSO"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: AgentBridge.isAgentWorking ? Theme.accent : Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Fila 2: Herramienta y objetivo actual
            Row {
                width: parent.width
                spacing: 6

                Text {
                    text: "›"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.accent
                }

                Text {
                    width: parent.width - 20
                    text: {
                        if (AgentBridge.isAgentWorking) {
                            let t = AgentBridge.currentTool || "Ejecutando"
                            let tgt = AgentBridge.currentTarget || ""
                            return t + (tgt ? (" · " + tgt) : "")
                        }
                        return "Rama: " + splitRoot.gitBranch + (splitRoot.gitDirty > 0 ? (" (+" + splitRoot.gitDirty + " mod)") : " (limpio)")
                    }
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: AgentBridge.isAgentWorking ? Theme.text : Theme.muted
                    elide: Text.ElideRight
                }
            }

            // Fila 3: Código o diff previo clickeable
            Rectangle {
                width: parent.width
                height: 18
                radius: 0
                color: Theme.surfaceSubtle
                border.color: Theme.separator
                border.width: 1

                Row {
                    anchors.fill: parent
                    anchors.margins: 2
                    anchors.leftMargin: 4
                    spacing: 4

                    Text {
                        text: AgentBridge.liveCodeSnippet ? ("✎ " + AgentBridge.liveCodeSnippet.file_path) : ("󰘬 " + splitRoot.gitBranch)
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        elide: Text.ElideRight
                        width: parent.width - 60
                    }

                    Text {
                        text: AgentBridge.filesModified.length > 0 ? (AgentBridge.filesModified.length + " arch.") : ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.accent
                        visible: AgentBridge.filesModified.length > 0
                    }
                }
            }
        }

        // Separador vertical
        Rectangle {
            width: 1
            height: parent.height - 4
            color: Theme.separator
            anchors.verticalCenter: parent.verticalCenter
        }

        // Control activo del agente
        Column {
            width: 240
            height: parent.height
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            // Fila 1: Cuota 5H + indicador
            Row {
                width: parent.width
                spacing: 6

                Text {
                    text: "5H CUOTA:"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                SegBar {
                    value: 0.65
                    segments: 6
                    blockWidth: 10
                    blockHeight: 8
                    activeColor: Theme.accent
                    inactiveColor: Theme.surfaceSubtle
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "65%"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Fila 2: Botón Ver Diffs
            Rectangle {
                width: parent.width
                height: 18
                radius: 0
                color: diffM.containsMouse ? Theme.surface : Theme.surfaceSubtle
                border.color: diffM.containsMouse ? Theme.accent : Theme.separator
                border.width: 1

                Row {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "󰘦"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.accent
                    }

                    Text {
                        text: "VER DIFFS (" + AgentBridge.filesModified.length + " archivos)"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: diffM.containsMouse ? Theme.accent : Theme.text
                    }
                }

                MouseArea {
                    id: diffM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Fsm.showDiffPreview = !Fsm.showDiffPreview
                    }
                }
            }

            // Fila 3: Botones Transcript e Interrumpir Turno
            Row {
                width: parent.width
                spacing: 6

                // [ Transcript / Inspector ]
                Rectangle {
                    width: (parent.width - 6) / 2
                    height: 18
                    radius: 0
                    color: trM.containsMouse ? Theme.surface : Theme.surfaceSubtle
                    border.color: trM.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 3
                        Text { text: "󰈙"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.muted }
                        Text {
                            text: "INSPECTOR"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            color: trM.containsMouse ? Theme.accent : Theme.muted
                        }
                    }

                    MouseArea {
                        id: trM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Fsm.ideViewExpanded = !Fsm.ideViewExpanded
                        }
                    }
                }

                // [ Detener Turno ]
                Rectangle {
                    width: (parent.width - 6) / 2
                    height: 18
                    radius: 0
                    color: stopM.containsMouse ? "#2b1010" : Theme.surfaceSubtle
                    border.color: stopM.containsMouse ? Theme.danger : Theme.separator
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 3
                        Text { text: "󰓛"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.danger }
                        Text {
                            text: "DETENER"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: stopM.containsMouse ? Theme.danger : Theme.muted
                        }
                    }

                    MouseArea {
                        id: stopM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: splitRoot.stopTurn()
                    }
                }
            }
        }
    }
}
