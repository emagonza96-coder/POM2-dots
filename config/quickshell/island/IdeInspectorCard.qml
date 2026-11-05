import QtQuick
import Quickshell
import ".."

Item {
    id: ideRoot
    anchors.fill: parent

    readonly property var snippet: AgentBridge.liveCodeSnippet
    readonly property string filePath: snippet ? (snippet.file_path || "src/main.rs") : (AgentBridge.currentTarget || "src/main.rs")
    readonly property string lang: snippet ? (snippet.lang || "CODE") : "CODE"
    readonly property string newCode: snippet ? (snippet.new_string || "") : ""
    readonly property string oldCode: snippet ? (snippet.old_string || "") : ""
    readonly property var pipeline: AgentBridge.stepPipeline.length > 0 ? AgentBridge.stepPipeline : [
        { name: "Read", status: "completed" },
        { name: "Edit", status: "running" },
        { name: "Bash", status: "pending" }
    ]
    readonly property var bashOutput: AgentBridge.liveBashOutput

    focus: true
    Keys.onSpacePressed: Fsm.ideViewExpanded = false
    Keys.onEscapePressed: {
        Fsm.ideViewExpanded = false
        Fsm.cancelHover()
    }

    // Efecto Typewriter (12ms por carácter para líneas añadidas §13.2)
    property int typedCharCount: 0
    property string fullTargetLine: newCode.length > 0 ? newCode.split("\n")[0] : "const RATIO = 0.25 // Configured"
    readonly property string animatedTypedText: fullTargetLine.substring(0, typedCharCount)

    Timer {
        id: typewriterTimer
        interval: 12
        running: ideRoot.visible && typedCharCount < fullTargetLine.length
        repeat: true
        onTriggered: {
            ideRoot.typedCharCount++
        }
    }

    onFullTargetLineChanged: {
        typedCharCount = 0
        typewriterTimer.restart()
    }

    Timer {
        id: blinkCursorTimer
        interval: 400
        running: ideRoot.visible
        repeat: true
        property bool showCursor: true
        onTriggered: showCursor = !showCursor
    }

    Column {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 4

        // ── TOP TOOLBAR ──────────────────────────────────────────────────────
        Item {
            width: parent.width
            height: 16

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    text: "LIVE // CODE INSPECTOR"
                    font.family: Theme.font
                    font.pixelSize: 8
                    font.bold: true
                    color: Theme.accent
                }

                Text {
                    text: "· " + (AgentBridge.currentProject || "POM-2 Project")
                    font.family: Theme.font
                    font.pixelSize: 8
                    color: Theme.muted
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Rectangle {
                    width: 58; height: 16
                    radius: 2
                    color: "transparent"
                    border.color: minBtnM.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "▲ MINIMIZE"
                        font.family: Theme.font
                        font.pixelSize: 7
                        font.bold: true
                        color: minBtnM.containsMouse ? Theme.accent : Theme.muted
                    }

                    MouseArea {
                        id: minBtnM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Fsm.ideViewExpanded = false
                    }
                }
            }
        }

        // ── CONTENIDO PRINCIPAL: DOS COLUMNAS ────────────────────────────────
        Row {
            width: parent.width
            height: parent.height - 22
            spacing: 6

            // =================================================================
            // COLUMNA IZQUIERDA (130px — Pipeline Checklist §13.2)
            // =================================================================
            Rectangle {
                width: 130
                height: parent.height
                radius: 4
                color: "#081109"
                border.color: Theme.separator
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 5

                    // Avatar procedural + Nombres
                    Row {
                        spacing: 6
                        width: parent.width

                        Rectangle {
                            width: 32; height: 32; radius: 3
                            color: "#040905"
                            border.color: Theme.separator
                            border.width: 1

                            Companion {
                                anchors.centerIn: parent
                                width: 26; height: 26
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            width: parent.width - 40

                            Text {
                                text: AgentBridge.currentProject || "core"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: Theme.text
                                elide: Text.ElideRight
                                width: parent.width
                            }

                            Text {
                                text: AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "CLAUDE"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.accent
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width; height: 1
                        color: Theme.separator
                    }

                    Text {
                        text: "PIPELINE CHECKLIST"
                        font.family: Theme.font
                        font.pixelSize: 7
                        font.bold: true
                        color: Theme.muted
                    }

                    // Checklist de últimos pasos del turno
                    Column {
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: ideRoot.pipeline

                            Row {
                                required property var modelData
                                width: parent.width
                                spacing: 5

                                Text {
                                    text: {
                                        if (modelData.status === "completed") return "[✓]"
                                        if (modelData.status === "running") return "[●]"
                                        return "[·]"
                                    }
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    font.bold: true
                                    color: {
                                        if (modelData.status === "completed") return Theme.accent
                                        if (modelData.status === "running") return Theme.amber
                                        return Theme.muted
                                    }
                                }

                                Text {
                                    text: modelData.name
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    color: modelData.status === "running" ? Theme.text : Theme.muted
                                    elide: Text.ElideRight
                                    width: parent.width - 24
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // COLUMNA DERECHA (Visor de Código + Terminal Runner)
            // =================================================================
            Column {
                width: parent.width - 136
                height: parent.height
                spacing: 4

                // ── CAJA DE CÓDIGO (Visor con Typewriter Effect) ─────────────
                Rectangle {
                    width: parent.width
                    height: parent.height - 52
                    radius: 4
                    color: "#0a130c"
                    border.color: Theme.border
                    border.width: 1
                    clip: true

                    Column {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 2

                        // Cabecera de archivo: [JS] kubejs/recipes.js ●
                        Item {
                            width: parent.width
                            height: 14

                            Row {
                                anchors.left: parent.left
                                anchors.right: liveFileDot.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6

                                Rectangle {
                                    width: 22; height: 12; radius: 2
                                    color: "#112213"
                                    border.color: Theme.accent
                                    border.width: 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text {
                                        anchors.centerIn: parent
                                        text: ideRoot.lang
                                        font.family: Theme.font
                                        font.pixelSize: 6
                                        font.bold: true
                                        color: Theme.accent
                                    }
                                }

                                Text {
                                    text: ideRoot.filePath
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    font.bold: true
                                    color: Theme.text
                                    elide: Text.ElideMiddle
                                    width: parent.width - 28
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Rectangle {
                                id: liveFileDot
                                width: 5; height: 5; radius: 3
                                color: Theme.accent
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.right: parent.right
                            }
                        }

                        Rectangle { width: parent.width; height: 1; color: "#132415" }

                        // Visor de líneas con efecto Typewriter
                        Column {
                            width: parent.width
                            spacing: 2

                            // Línea de contexto superior
                            Row {
                                spacing: 6
                                width: parent.width
                                Text { text: "10"; font.family: Theme.font; font.pixelSize: 7; color: Theme.muted; width: 28; horizontalAlignment: Text.AlignRight }
                                Text { text: "import { Tag } from './constants'"; font.family: Theme.font; font.pixelSize: 7; color: Theme.muted }
                            }

                            // Línea eliminada (-)
                            Rectangle {
                                width: parent.width
                                height: 14
                                color: "#261414"
                                visible: ideRoot.oldCode.length > 0

                                Rectangle { width: 2; height: parent.height; color: Theme.danger; anchors.left: parent.left }

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    spacing: 6

                                    Text { text: "12 -"; font.family: Theme.font; font.pixelSize: 7; color: Theme.danger; width: 28; horizontalAlignment: Text.AlignRight }
                                    Text {
                                        text: ideRoot.oldCode.length > 0 ? ideRoot.oldCode.split("\n")[0] : "const RATIO = 0.196"
                                        font.family: Theme.font; font.pixelSize: 7; color: Theme.danger
                                    }
                                }
                            }

                            // Línea añadida (+) con Typewriter y cursor █
                            Rectangle {
                                width: parent.width
                                height: 14
                                color: "#142618"

                                Rectangle { width: 2; height: parent.height; color: Theme.accent; anchors.left: parent.left }

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    spacing: 6

                                    Text { text: "12 +"; font.family: Theme.font; font.pixelSize: 7; color: Theme.accent; width: 28; horizontalAlignment: Text.AlignRight }
                                    Row {
                                        spacing: 1
                                        Text {
                                            text: ideRoot.animatedTypedText
                                            font.family: Theme.font; font.pixelSize: 7; font.bold: true; color: Theme.accent
                                        }
                                        Text {
                                            text: "█"
                                            font.family: Theme.font; font.pixelSize: 7; color: Theme.accent
                                            visible: blinkCursorTimer.showCursor
                                        }
                                    }
                                }
                            }

                            // Línea de contexto inferior
                            Row {
                                spacing: 6
                                width: parent.width
                                Text { text: "14"; font.family: Theme.font; font.pixelSize: 7; color: Theme.muted; width: 28; horizontalAlignment: Text.AlignRight }
                                Text { text: "export function calc(items) {"; font.family: Theme.font; font.pixelSize: 7; color: Theme.muted }
                            }
                        }
                    }
                }

                // ── SUB-CAJA DE TERMINAL (Bash Runner §13.2) ─────────────────
                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 4
                    color: "#081109"
                    border.color: Theme.separator
                    border.width: 1
                    clip: true

                    Column {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 2

                        // Línea 1: $ <comando>
                        Row {
                            spacing: 6
                            width: parent.width

                            Text {
                                text: "$"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: Theme.muted
                            }

                            Text {
                                text: ideRoot.bashOutput ? ideRoot.bashOutput.command : (AgentBridge.currentTarget || "./gradlew test")
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.text
                                elide: Text.ElideRight
                                width: parent.width - 20
                            }
                        }

                        // Línea 2: Resultado coloreado automáticamente
                        Row {
                            spacing: 6
                            width: parent.width

                            Text {
                                text: ideRoot.bashOutput ? (ideRoot.bashOutput.isFailed ? "✗" : "✓") : "✓"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: ideRoot.bashOutput ? (ideRoot.bashOutput.isFailed ? Theme.danger : Theme.accent) : Theme.accent
                            }

                            Text {
                                text: ideRoot.bashOutput ? ideRoot.bashOutput.lastLine : "RecipeTest > testRatio() PASSED (14ms)"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: {
                                    if (ideRoot.bashOutput) {
                                        if (ideRoot.bashOutput.isPassed) return Theme.accent
                                        if (ideRoot.bashOutput.isFailed) return Theme.danger
                                    }
                                    return Theme.accent
                                }
                                elide: Text.ElideRight
                                width: parent.width - 20
                            }
                        }
                    }
                }
            }
        }
    }
}

