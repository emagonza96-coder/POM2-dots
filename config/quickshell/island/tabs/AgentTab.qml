import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../.."

Item {
    id: agentTabRoot
    anchors.fill: parent

    // ── Sub-vista activa: "chat" | "telemetry" | "settings" ──────────────────
    property string activeView: "chat"

    // ── Propiedades de Chat (§11) ────────────────────────────────────────────
    property string chatText: AgentBridge.chatStreamText || ""
    property bool isStreaming: AgentBridge.isChatStreaming
    property string activeCliAgent: "claude"

    // ── Propiedades de Hooks (§9.2) ──────────────────────────────────────────
    property var agentStatusMap: ({ "claude": false, "gemini": false, "opencode": false, "codex": false })
    property string selectedAgentForInstall: ""
    property string previewDiffText: ""
    property string previewTargetFile: ""
    property bool autoApproveFromIsland: true
    property bool showIdeInspector: false

    // ── Procesos ─────────────────────────────────────────────────────────────
    Process { id: actionProc }
    Process { id: clipProc }

    Process {
        id: tabChatProc
        stdout: StdioCollector {
            id: tabChatCollector
            onTextChanged: {
                AgentBridge.chatStreamText = tabChatCollector.text
            }
        }
        onStarted: {
            AgentBridge.isChatStreaming = true
        }
        onExited: {
            AgentBridge.isChatStreaming = false
        }
    }

    Process {
        id: hookCheckProc
        command: ["test", "-x", Quickshell.env("HOME") + "/.config/quickshell/scripts/pom2-hook"]
        property bool hookInstalled: false
        onExited: (code) => { hookCheckProc.hookInstalled = (code === 0) }
    }

    Process {
        id: agentsStatusProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/pom2-hook-install", "--check"]
        stdout: StdioCollector { id: statusCollector }
        onExited: (code) => {
            if (code === 0) {
                try {
                    agentTabRoot.agentStatusMap = JSON.parse(statusCollector.text.trim())
                } catch(e) {}
            }
        }
    }

    Process {
        id: previewProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/pom2-hook-install", "--agent", agentTabRoot.selectedAgentForInstall, "--preview"]
        stdout: StdioCollector { id: previewCollector }
        onExited: (code) => {
            if (code === 0) {
                try {
                    let res = JSON.parse(previewCollector.text.trim())
                    agentTabRoot.previewDiffText = res.diff || ""
                    agentTabRoot.previewTargetFile = res.target || ""
                } catch(e) {}
            }
        }
    }

    Process {
        id: applyProc
        stdout: StdioCollector { id: applyCollector }
        onExited: (code) => {
            agentTabRoot.selectedAgentForInstall = ""
            agentTabRoot.previewDiffText = ""
            agentsStatusProc.running = true
        }
    }

    Timer {
        id: cursorTimer
        interval: 500
        running: agentTabRoot.isStreaming
        repeat: true
        property bool showCursor: true
        onTriggered: showCursor = !showCursor
    }

    Component.onCompleted: {
        hookCheckProc.running = true
        agentsStatusProc.running = true
    }

    function sendChat(prompt) {
        if (!prompt || prompt.trim().length === 0) return
        AgentBridge.chatStreamText = ""
        AgentBridge.isChatStreaming = true
        let escaped = prompt.replace(/'/g, "'\\''")
        let cmd = activeCliAgent === "gemini" 
            ? ("gemini -p '" + escaped + "' 2>&1") 
            : ("claude -p '" + escaped + "' || gemini -p '" + escaped + "' 2>&1")
        tabChatProc.command = ["bash", "-c", cmd]
        tabChatProc.running = true
    }

    function copyText(txt) {
        if (!txt) return
        clipProc.exec(["bash", "-c", "printf '%s' " + JSON.stringify(txt) + " | wl-copy"])
    }

    function runInTerminal(cmd) {
        if (!cmd) return
        actionProc.exec(["kitty", "--hold", "sh", "-c", cmd])
    }

    // ── CONTENEDOR PRINCIPAL ─────────────────────────────────────────────────
    Column {
        anchors.fill: parent
        spacing: 0

        // ── BARRA DE SUB-PESTAÑAS TÁCTICAS ───────────────────────────────────
        Item {
            width: parent.width
            height: 24

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.separator
            }

            Row {
                anchors.fill: parent
                spacing: 0

                Repeater {
                    model: [
                        { key: "chat",      label: "01 // CHAT RÁPIDO" },
                        { key: "telemetry", label: "02 // TELEMETRÍA & DIFFS" },
                        { key: "settings",  label: "03 // AJUSTES & HOOKS" }
                    ]

                    Item {
                        required property var modelData
                        width: parent.width / 3
                        height: parent.height
                        property bool isActive: agentTabRoot.activeView === modelData.key
                        property bool isHov: subTabMouse.containsMouse

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 2
                            width: isActive ? parent.width * 0.75 : 0
                            color: Theme.accent
                            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: isActive
                            color: isActive ? Theme.accent : (isHov ? Theme.text : Theme.muted)
                        }

                        MouseArea {
                            id: subTabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: agentTabRoot.activeView = modelData.key
                        }
                    }
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // VISTA 1: CHAT RÁPIDO & STREAMING CLI (§11)
        // ═════════════════════════════════════════════════════════════════════
        Item {
            width: parent.width
            height: parent.height - 24
            visible: agentTabRoot.activeView === "chat"

            Column {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                // Header de Chat: Selección de CLI y Acciones
                Item {
                    width: parent.width
                    height: 20

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Rectangle {
                            width: 6; height: 6; radius: 3
                            color: agentTabRoot.isStreaming ? Theme.accent : Theme.separator
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "CLI // " + agentTabRoot.activeCliAgent.toUpperCase()
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: true
                            color: Theme.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        // Selector de CLI
                        Row {
                            spacing: 3
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: 44; height: 16
                                color: agentTabRoot.activeCliAgent === "claude" ? "#112213" : "#081109"
                                border.color: agentTabRoot.activeCliAgent === "claude" ? Theme.accent : Theme.separator
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "CLAUDE"
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    font.bold: true
                                    color: agentTabRoot.activeCliAgent === "claude" ? Theme.accent : Theme.muted
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: agentTabRoot.activeCliAgent = "claude"
                                }
                            }

                            Rectangle {
                                width: 44; height: 16
                                color: agentTabRoot.activeCliAgent === "gemini" ? "#112213" : "#081109"
                                border.color: agentTabRoot.activeCliAgent === "gemini" ? Theme.accent : Theme.separator
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "GEMINI"
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    font.bold: true
                                    color: agentTabRoot.activeCliAgent === "gemini" ? Theme.accent : Theme.muted
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: agentTabRoot.activeCliAgent = "gemini"
                                }
                            }
                        }
                    }

                    // Acciones: Adjuntar ventana, Copiar y Limpiar
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Rectangle {
                            width: 52; height: 16
                            color: "#0a190c"
                            border.color: Theme.accent
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "+ VENTANA"
                                font.family: Theme.font
                                font.pixelSize: 7
                                font.bold: true
                                color: Theme.accent
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    AgentBridge.getActiveHyprlandWindow((win) => {
                                        if (win && (win.class || win.title)) {
                                            let label = win.class ? (win.class + " (" + (win.title || "").substring(0, 24) + ")") : win.title
                                            chatField.text = "[Contexto: " + label + "] " + chatField.text
                                            chatField.forceActiveFocus()
                                        }
                                    })
                                }
                            }
                        }

                        Rectangle {
                            width: 36; height: 16
                            color: "transparent"
                            border.color: Theme.separator
                            border.width: 1
                            visible: agentTabRoot.chatText.length > 0

                            Text {
                                anchors.centerIn: parent
                                text: "COPY"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.muted
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: agentTabRoot.copyText(agentTabRoot.chatText)
                            }
                        }

                        Rectangle {
                            width: 38; height: 16
                            color: "transparent"
                            border.color: Theme.separator
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "CLEAR"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.muted
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: AgentBridge.chatStreamText = ""
                            }
                        }
                    }
                }

                // Área de Respuesta / Stream en vivo
                Rectangle {
                    width: parent.width
                    height: parent.height - 58
                    radius: 0
                    color: "#050b06"
                    border.color: Theme.border
                    border.width: 1
                    clip: true

                    Flickable {
                        id: chatFlick
                        anchors.fill: parent
                        anchors.margins: 8
                        contentWidth: width
                        contentHeight: chatStreamCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        clip: true

                        Column {
                            id: chatStreamCol
                            width: parent.width
                            spacing: 4

                            Text {
                                width: parent.width
                                text: agentTabRoot.chatText.length > 0 ? agentTabRoot.chatText : "Escribe una consulta abajo para interactuar directamente con tu suscripción CLI sin consumir API keys..."
                                font.family: Theme.font
                                font.pixelSize: 8
                                color: agentTabRoot.chatText.length > 0 ? Theme.text : Theme.muted
                                wrapMode: Text.Wrap
                            }

                            // Cursor de bloque parpadeante (§11.2)
                            Text {
                                text: "█"
                                font.family: Theme.font
                                font.pixelSize: 9
                                color: Theme.accent
                                visible: agentTabRoot.isStreaming && cursorTimer.showCursor
                            }
                        }

                        onContentHeightChanged: {
                            if (agentTabRoot.isStreaming) chatFlick.contentY = Math.max(0, contentHeight - height)
                        }
                    }
                }

                // Input de Consulta Rápida
                Rectangle {
                    width: parent.width
                    height: 26
                    radius: 0
                    color: "#081109"
                    border.color: chatField.activeFocus ? Theme.accent : Theme.separator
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
                            id: chatField
                            width: parent.width - 48
                            font.family: Theme.font
                            font.pixelSize: 9
                            color: Theme.text
                            clip: true
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                text: "Preguntar al agente... [⏎]"
                                font.family: Theme.font
                                font.pixelSize: 8
                                color: Theme.separator
                                visible: !chatField.text && !chatField.activeFocus
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            onAccepted: {
                                if (text.trim().length > 0) {
                                    agentTabRoot.sendChat(text)
                                    text = ""
                                }
                            }
                        }

                        Rectangle {
                            width: 24; height: 18
                            color: Theme.border
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                anchors.centerIn: parent
                                text: "⏎"
                                font.pixelSize: 8
                                color: Theme.bg
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: chatField.accepted()
                            }
                        }
                    }
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // VISTA 2: TELEMETRÍA VIVA, PERMISOS & DIFFS (§9 & §10)
        // ═════════════════════════════════════════════════════════════════════
        Item {
            width: parent.width
            height: parent.height - 24
            visible: agentTabRoot.activeView === "telemetry"

            Column {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                // Header de Telemetría: Estado en Vivo
                Rectangle {
                    width: parent.width
                    height: 36
                    radius: 0
                    color: "#081109"
                    border.color: AgentBridge.isAgentWorking ? Theme.border : Theme.separator
                    border.width: 1

                    Item {
                        anchors.fill: parent
                        anchors.margins: 6

                        // Badges de Telemetría a la derecha
                        Row {
                            id: telemetryBadgesRow
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Rectangle {
                                height: 16
                                width: modCountTxt.implicitWidth + 8
                                color: "#050d06"
                                border.color: Theme.separator
                                border.width: 1

                                Text {
                                    id: modCountTxt
                                    anchors.centerIn: parent
                                    text: "MODS: " + AgentBridge.filesModified.length
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    font.bold: true
                                    color: Theme.amber
                                }
                            }

                            Rectangle {
                                height: 16
                                width: histCountTxt.implicitWidth + 8
                                color: "#050d06"
                                border.color: Theme.separator
                                border.width: 1

                                Text {
                                    id: histCountTxt
                                    anchors.centerIn: parent
                                    text: "CALLS: " + AgentBridge.recentHistory.length
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    font.bold: true
                                    color: Theme.muted
                                }
                            }

                            // Botón de alternar Visor IDE / Código en vivo (§13)
                            Rectangle {
                                height: 16
                                width: ideToggleTxt.implicitWidth + 8
                                color: agentTabRoot.showIdeInspector ? "#112213" : "#050d06"
                                border.color: agentTabRoot.showIdeInspector ? Theme.accent : Theme.separator
                                border.width: 1

                                Text {
                                    id: ideToggleTxt
                                    anchors.centerIn: parent
                                    text: agentTabRoot.showIdeInspector ? "HISTORIAL" : "IDE CÓDIGO"
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    font.bold: true
                                    color: agentTabRoot.showIdeInspector ? Theme.accent : Theme.text
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: agentTabRoot.showIdeInspector = !agentTabRoot.showIdeInspector
                                }
                            }
                        }

                        // Info a la izquierda (delimitada dinámicamente para no sobreponerse)
                        Row {
                            anchors.left: parent.left
                            anchors.right: telemetryBadgesRow.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            Rectangle {
                                width: 7; height: 7; radius: 4
                                color: {
                                    if (AgentBridge.currentRequest !== null) return Theme.amber
                                    if (AgentBridge.isAgentWorking) return Theme.accent
                                    if (AgentBridge.lastStoppedSession !== null) return Theme.accent
                                    return Theme.muted
                                }
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Column {
                                width: parent.width - 13
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Text {
                                    width: parent.width
                                    text: {
                                        if (AgentBridge.currentRequest !== null) return "PERMISO // " + (AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "AGENTE")
                                        if (AgentBridge.isAgentWorking) return "ACTIVO // " + (AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "AGENTE") + " · " + (AgentBridge.currentTool || "TOOL").toUpperCase()
                                        if (AgentBridge.lastStoppedSession !== null) return "COMPLETO // " + (AgentBridge.lastStoppedSession.project || "PROYECTO")
                                        return "STANDBY // EN ESPERA"
                                    }
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    font.bold: true
                                    color: AgentBridge.currentRequest !== null ? Theme.amber : (AgentBridge.isAgentWorking ? Theme.accent : Theme.text)
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: AgentBridge.currentTarget || (AgentBridge.currentRequest ? (AgentBridge.currentRequest.filePath || AgentBridge.currentRequest.command || "") : "Esperando hooks...")
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    color: Theme.muted
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                // SI EL USUARIO ACTIVÓ EL VISOR IDE / CÓDIGO EN VIVO (§13)
                Item {
                    width: parent.width
                    height: parent.height - 46
                    visible: agentTabRoot.showIdeInspector

                    IdeInspectorCard {
                        anchors.fill: parent
                    }
                }

                // SI HAY PERMISO PENDIENTE: Tarjeta de Aprobación Directa en la pestaña
                Rectangle {
                    width: parent.width
                    height: parent.height - 46
                    radius: 0
                    color: "#081109"
                    border.color: Theme.amber
                    border.width: 1
                    visible: !agentTabRoot.showIdeInspector && AgentBridge.currentRequest !== null

                    Column {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6

                        Row {
                            width: parent.width
                            spacing: 8

                            Text {
                                text: "SOLICITUD DE PERMISO PENDIENTE"
                                font.family: Theme.font
                                font.pixelSize: 9
                                font.bold: true
                                color: Theme.amber
                            }

                            Text {
                                text: "· " + (AgentBridge.currentRequest ? AgentBridge.currentRequest.toolName : "")
                                font.family: Theme.font
                                font.pixelSize: 8
                                color: Theme.text
                            }
                        }

                        // Detalle / Diff sintético
                        Rectangle {
                            width: parent.width
                            height: parent.height - 62
                            color: "#030704"
                            border.color: Theme.separator
                            border.width: 1
                            clip: true

                            Flickable {
                                anchors.fill: parent
                                anchors.margins: 6
                                contentWidth: width
                                contentHeight: permDetailCol.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds

                                Column {
                                    id: permDetailCol
                                    width: parent.width
                                    spacing: 3

                                    Text {
                                        width: parent.width
                                        text: {
                                            if (!AgentBridge.currentRequest) return ""
                                            let r = AgentBridge.currentRequest
                                            return r.command || r.filePath || JSON.stringify(r.toolInput || {}, null, 2)
                                        }
                                        font.family: Theme.font
                                        font.pixelSize: 8
                                        color: Theme.text
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }

                        // Matriz de 4 botones (§9.2)
                        Row {
                            anchors.right: parent.right
                            spacing: 6

                            Rectangle {
                                width: 56; height: 22; color: "transparent"; border.color: Theme.separator; border.width: 1
                                Text { anchors.centerIn: parent; text: "Deny (Esc)"; font.family: Theme.font; font.pixelSize: 8; color: Theme.muted }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: AgentBridge.deny() }
                            }
                            Rectangle {
                                width: 68; height: 22; color: "transparent"; border.color: Theme.separator; border.width: 1
                                Text { anchors.centerIn: parent; text: "Terminal (T)"; font.family: Theme.font; font.pixelSize: 8; color: Theme.text }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: AgentBridge.terminal(AgentBridge.currentRequest.requestId) }
                            }
                            Rectangle {
                                width: 62; height: 22; color: Theme.border; border.color: Theme.accent; border.width: 1
                                Text { anchors.centerIn: parent; text: "Allow (⏎)"; font.family: Theme.font; font.pixelSize: 8; font.bold: true; color: Theme.accent }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: AgentBridge.allow() }
                            }
                            Rectangle {
                                width: 56; height: 22; color: "#112213"; border.color: Theme.accent; border.width: 1
                                Text { anchors.centerIn: parent; text: "Always"; font.family: Theme.font; font.pixelSize: 8; font.bold: true; color: Theme.accent }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: AgentBridge.always() }
                            }
                        }
                    }
                }

                // SI NO HAY PERMISO: Vista de dos paneles (Actividad Reciente | Archivos Modificados)
                Row {
                    width: parent.width
                    height: parent.height - 46
                    spacing: 8
                    visible: !agentTabRoot.showIdeInspector && AgentBridge.currentRequest === null

                    // PANEL IZQUIERDO: Registro de actividad reciente
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: parent.height
                        color: "#081109"
                        border.color: Theme.separator
                        border.width: 1

                        Column {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4

                            Text {
                                text: "[ ACTIVIDAD // HISTORIAL ]"
                                font.family: Theme.font
                                font.pixelSize: 7
                                font.bold: true
                                color: Theme.muted
                            }

                            Flickable {
                                width: parent.width
                                height: parent.height - 18
                                contentWidth: width
                                contentHeight: histEventsCol.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds
                                clip: true

                                Column {
                                    id: histEventsCol
                                    width: parent.width
                                    spacing: 3

                                    Repeater {
                                        model: AgentBridge.recentHistory.length > 0 ? AgentBridge.recentHistory.slice(0, 8) : []

                                        Row {
                                            required property var modelData
                                            width: parent.width
                                            spacing: 4

                                            Text {
                                                text: modelData.time || "--:--"
                                                font.family: Theme.font
                                                font.pixelSize: 7
                                                color: Theme.muted
                                                width: 26
                                                horizontalAlignment: Text.AlignLeft
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            Text {
                                                text: modelData.status === "ok" ? "󰄬" : (modelData.status === "error" ? "󰅖" : "󰑮")
                                                font.family: Theme.font
                                                font.pixelSize: 7
                                                color: modelData.status === "ok" ? Theme.accent : (modelData.status === "error" ? Theme.danger : Theme.amber)
                                                width: 10
                                                horizontalAlignment: Text.AlignCenter
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            Text {
                                                text: "[" + (modelData.category || "TOOL") + "]"
                                                font.family: Theme.font
                                                font.pixelSize: 7
                                                font.bold: true
                                                color: Theme.accent
                                                width: 36
                                                elide: Text.ElideRight
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            Text {
                                                text: modelData.target || modelData.tool || ""
                                                font.family: Theme.font
                                                font.pixelSize: 7
                                                color: Theme.text
                                                elide: Text.ElideRight
                                                width: Math.max(20, parent.width - 88)
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                        }
                                    }

                                    Text {
                                        text: "Sin actividad registrada en esta sesión."
                                        font.family: Theme.font
                                        font.pixelSize: 7
                                        color: Theme.muted
                                        visible: AgentBridge.recentHistory.length === 0
                                    }
                                }
                            }
                        }
                    }

                    // PANEL DERECHO: Archivos Modificados / Resumen Stop
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: parent.height
                        color: "#081109"
                        border.color: Theme.separator
                        border.width: 1

                        Column {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4

                            Text {
                                text: "[ ARCHIVOS MODIFICADOS ]"
                                font.family: Theme.font
                                font.pixelSize: 7
                                font.bold: true
                                color: Theme.muted
                            }

                            Flickable {
                                width: parent.width
                                height: parent.height - (lastStopBox.visible ? 70 : 18)
                                contentWidth: width
                                contentHeight: filesCol.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds
                                clip: true

                                Column {
                                    id: filesCol
                                    width: parent.width
                                    spacing: 3

                                    Repeater {
                                        model: AgentBridge.filesModified

                                        Row {
                                            required property var modelData
                                            width: parent.width
                                            spacing: 4

                                            Text {
                                                text: "✎"
                                                font.family: Theme.font
                                                font.pixelSize: 8
                                                color: Theme.accent
                                            }

                                            Text {
                                                text: modelData
                                                font.family: Theme.font
                                                font.pixelSize: 7
                                                color: Theme.text
                                                elide: Text.ElideMiddle
                                                width: parent.width - 16
                                            }
                                        }
                                    }

                                    Text {
                                        text: "Ningún archivo modificado aún."
                                        font.family: Theme.font
                                        font.pixelSize: 7
                                        color: Theme.muted
                                        visible: AgentBridge.filesModified.length === 0
                                    }
                                }
                            }

                            // Caja de último resumen Stop (§9.1)
                            Rectangle {
                                id: lastStopBox
                                width: parent.width
                                height: 50
                                color: "#040905"
                                border.color: Theme.border
                                border.width: 1
                                visible: AgentBridge.lastStoppedSession !== null

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    spacing: 2

                                    Text {
                                        text: "ÚLTIMO RESUMEN (STOP):"
                                        font.family: Theme.font
                                        font.pixelSize: 7
                                        font.bold: true
                                        color: Theme.accent
                                    }

                                    Text {
                                        text: AgentBridge.lastStoppedSession ? (AgentBridge.lastStoppedSession.summary_preview || "Tarea finalizada.") : ""
                                        font.family: Theme.font
                                        font.pixelSize: 7
                                        color: Theme.text
                                        elide: Text.ElideRight
                                        width: parent.width
                                        maximumLineCount: 2
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // VISTA 3: AJUSTES // HOOKS Y PREVISUALIZACIÓN DE DIFFS (§9.2)
        // ═════════════════════════════════════════════════════════════════════
        Item {
            width: parent.width
            height: parent.height - 24
            visible: agentTabRoot.activeView === "settings"

            Column {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                // Estado del hook pom2-hook
                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 0
                    color: "#081109"
                    border.color: hookCheckProc.hookInstalled ? Theme.border : Theme.amber
                    border.width: 1

                    Column {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 2

                        Row {
                            spacing: 8

                            Rectangle {
                                width: 6; height: 6; radius: 3
                                color: hookCheckProc.hookInstalled ? Theme.accent : Theme.amber
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "pom2-hook"
                                font.family: Theme.font
                                font.pixelSize: 9
                                font.bold: true
                                color: Theme.text
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Rectangle {
                                height: 14
                                width: hookStatusTxt.implicitWidth + 8
                                color: hookCheckProc.hookInstalled ? "#0d1f0f" : "#1f1500"
                                border.color: hookCheckProc.hookInstalled ? Theme.border : Theme.amber
                                border.width: 1
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: hookStatusTxt
                                    anchors.centerIn: parent
                                    text: hookCheckProc.hookInstalled ? "INSTALLED" : "NOT FOUND"
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    font.bold: true
                                    color: hookCheckProc.hookInstalled ? Theme.accent : Theme.amber
                                }
                            }
                        }

                        Text {
                            text: "~/.config/quickshell/scripts/pom2-hook  //  socket: $XDG_RUNTIME_DIR/pom2.sock"
                            font.family: Theme.font
                            font.pixelSize: 7
                            color: Theme.muted
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }
                }

                // ── MODO DIFF PREVIEW INTERACTIVO (spec §9.2) ────────────────
                Rectangle {
                    width: parent.width
                    height: parent.height - 56
                    radius: 0
                    color: "#081109"
                    border.color: Theme.accent
                    border.width: 1
                    visible: agentTabRoot.selectedAgentForInstall !== ""

                    Column {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6

                        Text {
                            text: "Vista previa de " + agentTabRoot.previewTargetFile + ":"
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: true
                            color: Theme.accent
                        }

                        Rectangle {
                            width: parent.width
                            height: parent.height - 52
                            color: "#030704"
                            border.color: Theme.separator
                            border.width: 1
                            clip: true

                            Flickable {
                                anchors.fill: parent
                                anchors.margins: 4
                                contentWidth: width
                                contentHeight: diffContentCol.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds

                                Column {
                                    id: diffContentCol
                                    width: parent.width
                                    spacing: 1

                                    Repeater {
                                        model: agentTabRoot.previewDiffText.split("\n")
                                        Text {
                                            required property var modelData
                                            text: modelData
                                            font.family: Theme.font
                                            font.pixelSize: 7
                                            color: {
                                                if (modelData.startsWith("+") && !modelData.startsWith("+++")) return Theme.accent
                                                if (modelData.startsWith("-") && !modelData.startsWith("---")) return Theme.danger
                                                if (modelData.startsWith("@@")) return Theme.amber
                                                return Theme.muted
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            spacing: 8

                            Rectangle {
                                width: 56; height: 20; color: "transparent"; border.color: Theme.separator; border.width: 1
                                Text { anchors.centerIn: parent; text: "Cancel"; font.family: Theme.font; font.pixelSize: 8; color: Theme.muted }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        agentTabRoot.selectedAgentForInstall = ""
                                        agentTabRoot.previewDiffText = ""
                                    }
                                }
                            }

                            Rectangle {
                                width: 90; height: 20; color: Theme.border; border.color: Theme.accent; border.width: 1
                                Text { anchors.centerIn: parent; text: "Confirm write"; font.family: Theme.font; font.pixelSize: 8; font.bold: true; color: Theme.accent }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        applyProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/pom2-hook-install", "--agent", agentTabRoot.selectedAgentForInstall, "--apply"]
                                        applyProc.running = true
                                    }
                                }
                            }
                        }
                    }
                }

                // ── LISTA DE AGENTES SOPORTADOS (spec §9.2) ───────────────────
                Column {
                    width: parent.width
                    spacing: 6
                    visible: agentTabRoot.selectedAgentForInstall === ""

                    Text {
                        text: "[ AGENTES SOPORTADOS ]"
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: true
                        color: Theme.muted
                    }

                    Grid {
                        width: parent.width
                        columns: 2
                        spacing: 6

                        Repeater {
                            model: [
                                { name: "Claude Code",   key: "claude" },
                                { name: "Gemini CLI",    key: "gemini" },
                                { name: "OpenCode",      key: "opencode" },
                                { name: "Codex",         key: "codex" }
                            ]

                            Rectangle {
                                required property var modelData
                                width: (parent.width - 6) / 2
                                height: 48
                                radius: 0
                                color: "#081109"
                                border.color: agentTabRoot.agentStatusMap[modelData.key] ? Theme.accent : Theme.separator
                                border.width: 1

                                readonly property bool isInstalled: !!agentTabRoot.agentStatusMap[modelData.key]

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    spacing: 3

                                    Item {
                                        width: parent.width
                                        height: 16

                                        Rectangle {
                                            id: actionBtnRect
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: 15
                                            width: actionBtnTxt.implicitWidth + 8
                                            color: isInstalled ? "#0d1f0f" : "#1f1500"
                                            border.color: isInstalled ? Theme.accent : Theme.amber
                                            border.width: 1

                                            Text {
                                                id: actionBtnTxt
                                                anchors.centerIn: parent
                                                text: isInstalled ? "Installed" : "Install hooks"
                                                font.family: Theme.font
                                                font.pixelSize: 7
                                                font.bold: true
                                                color: isInstalled ? Theme.accent : Theme.amber
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                hoverEnabled: !isInstalled
                                                cursorShape: isInstalled ? Qt.ArrowCursor : Qt.PointingHandCursor
                                                onClicked: {
                                                    if (!isInstalled) {
                                                        agentTabRoot.selectedAgentForInstall = modelData.key
                                                        previewProc.running = true
                                                    }
                                                }
                                            }
                                        }

                                        Row {
                                            anchors.left: parent.left
                                            anchors.right: actionBtnRect.left
                                            anchors.rightMargin: 6
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 6

                                            Rectangle {
                                                width: 6; height: 6; radius: 3
                                                color: isInstalled ? Theme.accent : Theme.separator
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            Text {
                                                text: modelData.name
                                                font.family: Theme.font
                                                font.pixelSize: 8
                                                font.bold: true
                                                color: isInstalled ? Theme.accent : Theme.text
                                                elide: Text.ElideRight
                                                width: parent.width - 12
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                        }
                                    }

                                    Text {
                                        text: isInstalled ? "[x] Permisos desde la isla" : ("--agent " + modelData.key)
                                        font.family: Theme.font
                                        font.pixelSize: 7
                                        color: isInstalled ? Theme.muted : Theme.separator
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                }
                            }
                        }
                    }

                    // Botón instalar en todos
                    Rectangle {
                        width: parent.width
                        height: 24
                        radius: 0
                        color: installBtn.containsMouse ? "#0d2210" : "#081109"
                        border.color: installBtn.containsMouse ? Theme.accent : Theme.separator
                        border.width: 1

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: "󰁕"
                                font.family: Theme.font
                                font.pixelSize: 11
                                color: installBtn.containsMouse ? Theme.accent : Theme.text
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "INSTALAR HOOKS EN TODOS LOS AGENTES"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: installBtn.containsMouse ? Theme.accent : Theme.text
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: installBtn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                applyProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/pom2-hook-install", "--all", "--apply"]
                                applyProc.running = true
                            }
                        }
                    }
                }
            }
        }
    }
}
