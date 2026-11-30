import QtQuick
import Quickshell
import ".."

Item {
    id: tickerRoot
    anchors.fill: parent

    readonly property var snippet: AgentBridge.liveCodeSnippet
    readonly property var bashOut: AgentBridge.liveBashOutput
    readonly property string filePath: snippet ? (snippet.file_path || "") : (AgentBridge.currentTarget || "")
    readonly property var lines: snippet ? (snippet.lines || []) : []
    readonly property int lineStart: snippet ? (snippet.line_start || 1) : 1
    readonly property string toolName: AgentBridge.currentTool || "Tool"
    readonly property string agentName: AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "CLAUDE"
    readonly property string projectName: AgentBridge.currentProject || "POM-2 Project"
    readonly property bool isBash: (toolName.toLowerCase().includes("bash") || toolName.toLowerCase().includes("run") || toolName.toLowerCase().includes("command") || (bashOut !== null && snippet === null))

    focus: true
    Keys.onSpacePressed: Fsm.ideViewExpanded = true

    Column {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 3

        // Fila 1: Ojo + Proyecto · Agente + Pasos
        Item {
            width: parent.width
            height: 14

            Row {
                anchors.left: parent.left
                anchors.right: stepCountTxt.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Eye {
                    width: 14; height: 14
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    width: 5; height: 5; radius: 3
                    color: AgentBridge.isAgentWorking ? Theme.accent : Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: tickerRoot.projectName + " · " + tickerRoot.agentName
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.text
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    width: parent.width - 27
                }
            }

            Text {
                id: stepCountTxt
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: (AgentBridge.currentStep > 0 ? (AgentBridge.currentStep + "/" + (AgentBridge.totalSteps || 4)) : "ACTIVE")
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSm
                font.bold: true
                color: Theme.muted
            }
        }

        // Fila 2: Icono herramienta + Ruta de archivo o comando
        Row {
            width: parent.width
            height: 14
            spacing: 5

            Text {
                text: tickerRoot.isBash ? "󰞷 BASH" : (tickerRoot.toolName.toLowerCase().includes("read") ? "󰈙 READ" : "󰘦 EDIT")
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSm
                font.bold: true
                color: tickerRoot.isBash ? Theme.amber : Theme.accent
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: tickerRoot.isBash ? ((tickerRoot.bashOut && tickerRoot.bashOut.command) || tickerRoot.filePath || "terminal command") : (tickerRoot.filePath || "inspection...")
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSm
                color: Theme.muted
                elide: Text.ElideMiddle
                width: parent.width - 60
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Fila 3: Recuadro interno táctico (código o terminal)
        Rectangle {
            width: parent.width
            height: 38
            radius: 0
            color: clickArea.containsMouse ? "#112213" : "#0e180f"
            border.color: clickArea.containsMouse ? Theme.accent : "#1e2e1f"
            border.width: 1
            clip: true

            // Vista para COMANDOS BASH / TERMINAL (§13.2 Sub-Caja de Terminal)
            Column {
                anchors.fill: parent
                anchors.margins: 4
                anchors.leftMargin: 6
                spacing: 2
                visible: tickerRoot.isBash

                Row {
                    spacing: 6
                    width: parent.width
                    Text {
                        text: "$"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: "#5a7a5e"
                        width: 10
                    }
                    Text {
                        text: (tickerRoot.bashOut && tickerRoot.bashOut.command) || tickerRoot.filePath || "Proceso de terminal activo..."
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.text
                        elide: Text.ElideRight
                        width: parent.width - 22
                    }
                }

                Row {
                    spacing: 6
                    width: parent.width
                    Text {
                        text: (tickerRoot.bashOut && tickerRoot.bashOut.isFailed) ? "✗" : ((tickerRoot.bashOut && tickerRoot.bashOut.isPassed) ? "✓" : "›")
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: (tickerRoot.bashOut && tickerRoot.bashOut.isFailed) ? Theme.danger : ((tickerRoot.bashOut && tickerRoot.bashOut.isPassed) ? Theme.accent : Theme.muted)
                        width: 10
                    }
                    Text {
                        text: (tickerRoot.bashOut && tickerRoot.bashOut.lastLine) || "Ejecutando comando..."
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: (tickerRoot.bashOut && tickerRoot.bashOut.isFailed) ? Theme.danger : ((tickerRoot.bashOut && tickerRoot.bashOut.isPassed) ? Theme.accent : Theme.muted)
                        elide: Text.ElideRight
                        width: parent.width - 22
                    }
                }
            }

            // Vista para ARCHIVOS DE CÓDIGO (Read / Edit)
            Column {
                anchors.fill: parent
                anchors.margins: 4
                anchors.leftMargin: 6
                spacing: 2
                visible: !tickerRoot.isBash

                Row {
                    spacing: 6
                    width: parent.width
                    Text {
                        text: String(tickerRoot.lineStart)
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        width: 16
                    }
                    Text {
                        text: tickerRoot.lines.length > 0 ? tickerRoot.lines[0] : "// Leyendo archivo..."
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.text
                        elide: Text.ElideRight
                        width: parent.width - 26
                    }
                }

                Row {
                    spacing: 6
                    width: parent.width
                    visible: tickerRoot.lines.length > 1
                    Text {
                        text: String(tickerRoot.lineStart + 1)
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        width: 16
                    }
                    Text {
                        text: tickerRoot.lines.length > 1 ? tickerRoot.lines[1] : ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.text
                        elide: Text.ElideRight
                        width: parent.width - 26
                    }
                }
            }

            MouseArea {
                id: clickArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Fsm.ideViewExpanded = true
            }
        }
    }
}

