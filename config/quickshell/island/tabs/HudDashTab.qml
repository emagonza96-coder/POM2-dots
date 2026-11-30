import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
import ".."

Item {
    id: hudDashRoot
    anchors.fill: parent

    property real currentBright: 0.75
    property string weatherTemp: "--°C"
    property string weatherIcon: "󰖐"
    property string weatherCondition: "Consultando..."
    property string gitBranch: "main"
    property int gitDirty: 0

    Process { id: actionProc }

    Process {
        id: initBrightProc
        command: ["brightnessctl", "g"]
        stdout: StdioCollector { id: curBrightCollector }
        onExited: {
            let cur = parseFloat(curBrightCollector.text.trim()) || 0
            if (maxBrightProc.maxVal > 0) {
                hudDashRoot.currentBright = cur / maxBrightProc.maxVal
            }
        }
    }

    Process {
        id: maxBrightProc
        property real maxVal: 255
        command: ["brightnessctl", "m"]
        stdout: StdioCollector { id: maxBrightCollector }
        onExited: {
            let m = parseFloat(maxBrightCollector.text.trim()) || 255
            maxBrightProc.maxVal = m
            initBrightProc.running = true
        }
    }

    function setBrightness(val) {
        hudDashRoot.currentBright = val
        actionProc.exec(["brightnessctl", "set", Math.round(val * 100) + "%"])
    }

    Process {
        id: weatherProc
        command: ["curl", "-s", "https://wttr.in/Puebla?format=%25t+%25C"]
        stdout: StdioCollector { id: weatherCollector }
        onExited: {
            let raw = weatherCollector.text.trim()
            if (!raw) return
            let clean = raw.replace(/\+/g, "")
            let parts = clean.split(" ")
            hudDashRoot.weatherTemp = parts[0]
            let cond = parts.slice(1).join(" ")
            hudDashRoot.weatherCondition = cond ? (cond.charAt(0).toUpperCase() + cond.slice(1)) : "Despejado"
            let lower = cond.toLowerCase()
            let icon = "󰖐"
            if (lower.includes("sunny") || lower.includes("clear"))        icon = "󰖙"
            else if (lower.includes("cloud") || lower.includes("overcast")) icon = "󰖐"
            else if (lower.includes("rain") || lower.includes("drizzle") || lower.includes("shower")) icon = "󰖖"
            else if (lower.includes("snow"))                               icon = "󰼶"
            else if (lower.includes("thunder") || lower.includes("storm")) icon = "󰖓"
            hudDashRoot.weatherIcon = icon
        }
    }

    Timer {
        interval: 300000
        running: hudDashRoot.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!weatherProc.running) weatherProc.running = true
        }
    }

    Process {
        id: gitStatusProc
        command: ["bash", "-c", "git rev-parse --abbrev-ref HEAD 2>/dev/null && git status --porcelain 2>/dev/null | wc -l"]
        stdout: StdioCollector { id: gitCollector }
        onExited: {
            let lines = gitCollector.text.trim().split("\n")
            if (lines.length > 0 && lines[0]) hudDashRoot.gitBranch = lines[0]
            if (lines.length > 1) hudDashRoot.gitDirty = parseInt(lines[1]) || 0
        }
    }

    Timer {
        interval: 6000
        running: hudDashRoot.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!gitStatusProc.running) gitStatusProc.running = true
        }
    }

    Component.onCompleted: {
        maxBrightProc.running = true
    }

    Row {
        id: mainRow
        anchors.fill: parent
        anchors.margins: 10
        spacing: 12

        // ── Columna 1: ENTORNO & CONTROL (320 px) ───────────────────────────
        Column {
            id: col1
            width: 320
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            // Fila 1: Slider de Brillo VU
            Rectangle {
                width: parent.width
                height: 30
                radius: 0
                color: Theme.surfaceSubtle
                border.color: Theme.separator
                border.width: 1

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        text: "󰃠 BRI"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    TacticalSlider {
                        width: parent.width - 90
                        height: parent.height
                        value: hudDashRoot.currentBright
                        maxVal: 1.0
                        totalBlocks: 16
                        onMoved: (v) => hudDashRoot.setBrightness(v)
                        onCommitted: (v) => hudDashRoot.setBrightness(v)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: Math.round(hudDashRoot.currentBright * 100) + "%"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.text
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Fila 2: Tarjeta Clima wttr.in
            Rectangle {
                width: parent.width
                height: 30
                radius: 0
                color: Theme.surfaceSubtle
                border.color: Theme.separator
                border.width: 1

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        text: hudDashRoot.weatherIcon
                        font.family: Theme.font
                        font.pixelSize: 15
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "METEO: " + hudDashRoot.weatherTemp + " · " + hudDashRoot.weatherCondition
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.text
                        elide: Text.ElideRight
                        width: parent.width - 34
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Fila 3: Accesos Rápidos
            Row {
                width: parent.width
                height: 28
                spacing: 6

                Repeater {
                    model: [
                        { label: "󰨞 VS Code", cmd: ["code"] },
                        { label: "󰆍 Kitty",   cmd: ["kitty"] },
                        { label: "󰊤 GitHub",  cmd: ["xdg-open", "https://github.com"] }
                    ]

                    Rectangle {
                        required property var modelData
                        width: (parent.width - 12) / 3
                        height: parent.height
                        radius: 0
                        color: lMouse.containsMouse ? Theme.surface : Theme.surfaceSubtle
                        border.color: lMouse.containsMouse ? Theme.accent : Theme.separator
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData.label
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            color: lMouse.containsMouse ? Theme.accent : Theme.muted
                        }

                        MouseArea {
                            id: lMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: actionProc.exec(parent.modelData.cmd)
                        }
                    }
                }
            }
        }

        // Separador vertical
        Rectangle {
            width: 1
            height: parent.height - 8
            color: Theme.separator
            anchors.verticalCenter: parent.verticalCenter
        }

        // ── Columna 2: AGENTE & CONTROL DE TURNO ───────────────────────────
        Column {
            id: col2
            width: mainRow.width - col1.width - (2 * mainRow.spacing) - 1
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7

            // Fila 1: Ojo, Proyecto, Badge y Cuota 5H
            Item {
                width: parent.width
                height: 22

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Eye {
                        width: 16
                        height: 16
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: AgentBridge.currentProject || "POM-2"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.text
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        height: 18
                        width: agBadge.implicitWidth + 8
                        radius: 0
                        color: Theme.surfaceSubtle
                        border.color: Theme.separator
                        border.width: 1
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            id: agBadge
                            anchors.centerIn: parent
                            text: "[" + (AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "ANTIGRAVITY") + "]"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            color: AgentBridge.isAgentWorking ? Theme.accent : Theme.muted
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        text: "5H:"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    SegBar {
                        value: 0.65
                        segments: 6
                        blockWidth: 9
                        blockHeight: 8
                        activeColor: Theme.accent
                        inactiveColor: Theme.surfaceSubtle
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "65%"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Fila 2: Herramienta y objetivo actual
            Row {
                width: parent.width
                height: 20
                spacing: 6

                Text {
                    text: "›"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    width: parent.width - 20
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        if (AgentBridge.isAgentWorking) {
                            let t = AgentBridge.currentTool || "Ejecutando"
                            let tgt = AgentBridge.currentTarget || ""
                            return t + (tgt ? (" · " + tgt) : "")
                        }
                        return "Rama: " + hudDashRoot.gitBranch + (hudDashRoot.gitDirty > 0 ? (" (+" + hudDashRoot.gitDirty + " mod)") : " (limpio)")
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
                height: 22
                radius: 0
                color: Theme.surfaceSubtle
                border.color: Theme.separator
                border.width: 1

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 6

                    Text {
                        text: AgentBridge.liveCodeSnippet ? ("✎ " + AgentBridge.liveCodeSnippet.file_path) : ("󰘬 " + hudDashRoot.gitBranch)
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        elide: Text.ElideRight
                        width: parent.width - 70
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: AgentBridge.filesModified.length > 0 ? (AgentBridge.filesModified.length + " arch.") : ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.accent
                        visible: AgentBridge.filesModified.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Fila 4: Botones de turno
            Row {
                width: parent.width
                height: 26
                spacing: 6

                // [ VER DIFFS ]
                Rectangle {
                    width: (parent.width - 12) * 0.42
                    height: parent.height
                    radius: 0
                    color: diffM.containsMouse ? Theme.surface : Theme.surfaceSubtle
                    border.color: diffM.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Text { text: "󰘦"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.accent }
                        Text {
                            text: "VER DIFFS (" + AgentBridge.filesModified.length + ")"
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
                        onClicked: Fsm.showDiffPreview = !Fsm.showDiffPreview
                    }
                }

                // [ INSPECTOR ]
                Rectangle {
                    width: (parent.width - 12) * 0.33
                    height: parent.height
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
                        onClicked: Fsm.ideViewExpanded = !Fsm.ideViewExpanded
                    }
                }

                // [ DETENER ]
                Rectangle {
                    width: (parent.width - 12) * 0.25
                    height: parent.height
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
                        onClicked: {
                            if (AgentBridge.currentRequest !== null) {
                                AgentBridge.deny(AgentBridge.currentRequest.requestId, "Turn stopped by user")
                            } else {
                                actionProc.exec(["python3", "-c", "import json, os; p='/tmp/pom2-agent.json'; d=json.load(open(p)) if os.path.exists(p) else {}; d['state']='idle'; d['active']=False; tmp=p+'.tmp'; open(tmp,'w').write(json.dumps(d)); os.replace(tmp, p)"])
                                AgentBridge.isAgentWorking = false
                            }
                        }
                    }
                }
            }
        }
    }
}
