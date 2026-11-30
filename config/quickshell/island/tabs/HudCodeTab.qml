import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
import ".."

Item {
    id: hudCodeRoot
    anchors.fill: parent

    readonly property string currentFile: {
        if (AgentBridge.liveCodeSnippet && AgentBridge.liveCodeSnippet.file_path) {
            return AgentBridge.liveCodeSnippet.file_path
        }
        if (AgentBridge.currentTarget) return AgentBridge.currentTarget
        return "sin archivo activo"
    }

    readonly property string fileName: {
        let f = currentFile
        return f.includes("/") ? f.split("/").pop() : f
    }

    readonly property string activeTool: (AgentBridge.currentTool || "").toLowerCase()

    Row {
        id: mainRow
        anchors.fill: parent
        anchors.margins: 6
        spacing: 10

        // ── Columna 1: Pipeline del Agente (~170 px) ─────────────────────────
        Column {
            id: col1
            width: 170
            spacing: 5
            anchors.verticalCenter: parent.verticalCenter

            // Cabecera del agente
            Row {
                spacing: 6
                width: parent.width

                Eye {
                    width: 15
                    height: 15
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "POM-2 // AGENT"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.text
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "[" + (AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "AGY") + "]"
                    font.family: Theme.font
                    font.pixelSize: 8
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Pipeline vertical de 4 pasos
            Column {
                width: parent.width
                spacing: 3

                Repeater {
                    model: [
                        { step: "Read", icon: "󰄬", desc: "read_file",  isCurrent: hudCodeRoot.activeTool.includes("read") || hudCodeRoot.activeTool.includes("view"), isPast: hudCodeRoot.activeTool.includes("edit") || hudCodeRoot.activeTool.includes("bash") },
                        { step: "Edit", icon: "✎", desc: "edit_file",  isCurrent: hudCodeRoot.activeTool.includes("edit") || hudCodeRoot.activeTool.includes("write"), isPast: hudCodeRoot.activeTool.includes("bash") },
                        { step: "Bash", icon: "󰞷", desc: "run_command",isCurrent: hudCodeRoot.activeTool.includes("bash") || hudCodeRoot.activeTool.includes("run"), isPast: false },
                        { step: "Done", icon: "󰄬", desc: "standby",    isCurrent: !AgentBridge.isAgentWorking, isPast: false }
                    ]

                    Rectangle {
                        id: stepRow
                        required property var modelData
                        width: parent.width
                        height: 18
                        radius: 0
                        color: stepRow.modelData.isCurrent ? "#112213" : "transparent"
                        border.color: stepRow.modelData.isCurrent ? Theme.accent : "transparent"
                        border.width: 1

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            spacing: 6

                            Text {
                                text: stepRow.modelData.icon
                                font.family: Theme.font
                                font.pixelSize: 10
                                color: stepRow.modelData.isCurrent ? Theme.accent : (stepRow.modelData.isPast ? Theme.text : Theme.muted)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: stepRow.modelData.step
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSm
                                font.bold: stepRow.modelData.isCurrent
                                color: stepRow.modelData.isCurrent ? Theme.accent : (stepRow.modelData.isPast ? Theme.text : Theme.muted)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "(" + stepRow.modelData.desc + ")"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.muted
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }

            // Cuota 5H y botón de diff
            Row {
                width: parent.width
                spacing: 6

                Text { text: "5H:"; font.family: Theme.font; font.pixelSize: 8; color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                SegBar {
                    value: 0.65
                    segments: 6
                    blockWidth: 7
                    blockHeight: 6
                    activeColor: Theme.accent
                    inactiveColor: Theme.surfaceSubtle
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text { text: "65%"; font.family: Theme.font; font.pixelSize: 8; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }

                Rectangle {
                    width: parent.width - 92
                    height: 18
                    radius: 0
                    color: fullDiffM.containsMouse ? Theme.surface : Theme.surfaceSubtle
                    border.color: fullDiffM.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: "󰘦 FULL DIFF"
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: true
                        color: fullDiffM.containsMouse ? Theme.accent : Theme.text
                    }

                    MouseArea {
                        id: fullDiffM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Fsm.showDiffPreview = true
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

        // ── Columna 2: Visor de Código / Diff Sintético ──────────────────────
        Rectangle {
            width: mainRow.width - col1.width - (2 * mainRow.spacing) - 1
            height: parent.height
            radius: 0
            color: Theme.surfaceDark
            border.color: Theme.separator
            border.width: 1

            Column {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4

                // Cabecera del archivo
                Item {
                    width: parent.width
                    height: 16

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            text: "󰘦"
                            font.family: Theme.font
                            font.pixelSize: 11
                            color: Theme.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: hudCodeRoot.fileName
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: Theme.text
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: hudCodeRoot.currentFile
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.muted
                        elide: Text.ElideLeft
                        width: Math.min(implicitWidth, parent.width - 160)
                    }
                }

                // Línea separadora
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.separator
                }

                // Líneas de código
                Flickable {
                    width: parent.width
                    height: parent.height - 16 - 1 - 22 - 12
                    contentWidth: codeCol.implicitWidth
                    contentHeight: codeCol.implicitHeight
                    clip: true

                    Column {
                        id: codeCol
                        spacing: 2
                        width: parent.width

                        Repeater {
                            model: {
                                if (AgentBridge.lastEvent && AgentBridge.lastEvent.payload && AgentBridge.lastEvent.payload.diff) {
                                    return AgentBridge.lastEvent.payload.diff.split("\n").slice(0, 5)
                                }
                                if (AgentBridge.liveCodeSnippet && AgentBridge.liveCodeSnippet.lines) {
                                    return AgentBridge.liveCodeSnippet.lines
                                }
                                return [
                                    "// Código en vivo o diff aparecerá aquí",
                                    "// durante las operaciones de edición o parche del agente"
                                ]
                            }

                            Row {
                                required property string modelData
                                required property int index
                                spacing: 8

                                readonly property bool isAdd: modelData.startsWith("+")
                                readonly property bool isDel: modelData.startsWith("-")

                                Text {
                                    text: String(index + 1)
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    color: Theme.muted
                                    width: 16
                                    horizontalAlignment: Text.AlignRight
                                }

                                Text {
                                    text: modelData
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    color: isAdd ? Theme.accent : (isDel ? Theme.danger : Theme.text)
                                    font.bold: isAdd || isDel
                                    elide: Text.ElideRight
                                    width: parent.width - 24
                                }
                            }
                        }
                    }
                }

                // Barra de botones inferior
                Row {
                    width: parent.width
                    height: 20
                    spacing: 6

                    Rectangle {
                        width: (parent.width - 6) / 2
                        height: parent.height
                        radius: 0
                        color: inspBtnM.containsMouse ? Theme.surface : Theme.surfaceSubtle
                        border.color: inspBtnM.containsMouse ? Theme.accent : Theme.separator
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰈙 INSPECTOR EXTENDIDO"
                            font.family: Theme.font
                            font.pixelSize: 8
                            color: inspBtnM.containsMouse ? Theme.accent : Theme.text
                        }

                        MouseArea {
                            id: inspBtnM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Fsm.ideViewExpanded = true
                        }
                    }

                    Rectangle {
                        width: (parent.width - 6) / 2
                        height: parent.height
                        radius: 0
                        color: stopBtnM.containsMouse ? "#2b1010" : Theme.surfaceSubtle
                        border.color: stopBtnM.containsMouse ? Theme.danger : Theme.separator
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰓛 DETENER TURNO"
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: true
                            color: stopBtnM.containsMouse ? Theme.danger : Theme.muted
                        }

                        MouseArea {
                            id: stopBtnM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (AgentBridge.currentRequest !== null) {
                                    AgentBridge.deny(AgentBridge.currentRequest.requestId, "Stopped by user")
                                } else {
                                    AgentBridge.isAgentWorking = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
