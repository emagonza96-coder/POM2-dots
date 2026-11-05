import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import ".."
import "../components"

Item {
    id: splitRoot
    anchors.fill: parent

    property bool showDiff: false

    function isSpotify(p) {
        if (!p) return false
        let id = String(p.identity || "").toLowerCase()
        let de = String(p.desktopEntry || "").toLowerCase()
        return id.includes("spotify") || de.includes("spotify")
    }

    readonly property var activePlayer: {
        if (!Mpris.players || !Mpris.players.values) return null
        return Mpris.players.values.find(p => p && splitRoot.isSpotify(p) && p.playbackState === MprisPlaybackState.Playing)
            || Mpris.players.values.find(p => p && splitRoot.isSpotify(p) && p.trackTitle && p.trackTitle.length > 0)
            || null
    }

    // Estado Git para la píldora de desarrollo (§6.4)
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

    Row {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8
        visible: !splitRoot.showDiff

        Column {
            width: 316
            height: parent.height
            spacing: 4

            // Fila 1: Cabecera con Ojo, Proyecto, Agente y Pasos
            Row {
                width: parent.width
                spacing: 8

                Rectangle {
                    width: 22
                    height: 22
                    radius: 3
                    color: "#0a140b"
                    border.color: Theme.separator
                    border.width: 1

                    Eye {
                        anchors.centerIn: parent
                    }
                }

                Rectangle {
                    width: 7
                    height: 7
                    radius: 4
                    color: AgentBridge.isAgentWorking ? Theme.accent : Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: AgentBridge.currentProject || "POM-2 Island"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.text
                    elide: Text.ElideRight
                    width: 130
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "[" + (AgentBridge.currentAgent || "system") + "]"
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: AgentBridge.currentStep > 0 ? (AgentBridge.currentStep + "/" + (AgentBridge.totalSteps || AgentBridge.currentStep)) : ""
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Fila 2: Herramienta en curso o detalle de reposo
            Row {
                width: parent.width
                spacing: 6

                readonly property bool hasBash: AgentBridge.liveBashOutput !== null
                readonly property string toolStr: AgentBridge.currentTool || "Working"

                Text {
                    text: AgentBridge.isAgentWorking ? (parent.hasBash ? "󰞷" : "›") : "•"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: AgentBridge.isAgentWorking ? Theme.accent : Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: {
                        if (AgentBridge.isAgentWorking) {
                            if (parent.hasBash && AgentBridge.liveBashOutput.command) {
                                return "Bash · " + AgentBridge.liveBashOutput.command
                            }
                            let tLower = (AgentBridge.currentTool || "").toLowerCase()
                            let target = AgentBridge.currentTarget || ""
                            let disp = target.includes("/") ? target.split("/").pop() : target
                            if (tLower.includes("bash") || tLower.includes("run") || tLower.includes("command")) {
                                return "Ejecutando · " + (target || "comando...")
                            }
                            if (tLower.includes("edit") || tLower.includes("replace")) {
                                return "Editando · " + (disp || "archivo...")
                            }
                            if (tLower.includes("write")) {
                                return "Creando · " + (disp || "archivo...")
                            }
                            if (tLower.includes("read") || tLower.includes("view") || tLower.includes("inspect")) {
                                return "Leyendo · " + (disp || "archivo...")
                            }
                            if (tLower.includes("grep") || tLower.includes("search") || tLower.includes("find")) {
                                return "Buscando · " + (target || "término...")
                            }
                            if (tLower.includes("list") || tLower.includes("dir")) {
                                return "Listando · " + (disp || "directorio...")
                            }
                            if (tLower.includes("ask") || tLower.includes("question")) {
                                return "Pregunta · Esperando respuesta del usuario..."
                            }
                            if (tLower.includes("inference") || tLower.includes("think")) {
                                return "Pensando · Analizando contexto..."
                            }
                            return (AgentBridge.currentTool || "Trabajando") + " · " + (disp || "procesando...")
                        }
                        return "En espera de comandos // HUD reposo"
                    }
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: AgentBridge.isAgentWorking ? Theme.text : Theme.muted
                    elide: Text.ElideMiddle
                    width: parent.width - 24
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Fila 3: Salida terminal en vivo o Diff summary interactivo (§6.4 & §13.2)
            Item {
                width: parent.width
                height: 20

                readonly property var bashOut: AgentBridge.liveBashOutput
                readonly property var lastPayload: AgentBridge.lastEvent ? (AgentBridge.lastEvent.payload || {}) : {}
                readonly property int adds: lastPayload.diff_additions || 0
                readonly property int dels: lastPayload.diff_deletions || 0
                readonly property string fpath: lastPayload.file_path || (String(AgentBridge.currentTarget || "").includes("/") ? AgentBridge.currentTarget.split("/").pop() : "")

                // Caso A: Línea de salida de Bash / Terminal
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    width: parent.width
                    visible: parent.bashOut !== null

                    Text {
                        text: "›"
                        font.family: Theme.font
                        font.pixelSize: 9
                        font.bold: true
                        color: parent.parent.bashOut && parent.parent.bashOut.isFailed ? Theme.danger : (parent.parent.bashOut && parent.parent.bashOut.isPassed ? Theme.accent : "#5a7a5e")
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: parent.parent.bashOut ? parent.parent.bashOut.lastLine : ""
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: parent.parent.bashOut && parent.parent.bashOut.isFailed ? Theme.danger : (parent.parent.bashOut && parent.parent.bashOut.isPassed ? Theme.accent : Theme.muted)
                        elide: Text.ElideMiddle
                        width: parent.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // Caso B: Diff de archivos modificados
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    visible: parent.bashOut === null && (parent.fpath !== "" || parent.adds > 0 || parent.dels > 0)

                    Text {
                        text: "› " + (parent.fpath || "patch")
                        font.family: Theme.font
                        font.pixelSize: 9
                        color: Theme.text
                        elide: Text.ElideMiddle
                        width: 180
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "+" + parent.adds
                        font.family: Theme.font
                        font.pixelSize: 9
                        font.bold: true
                        color: Theme.accent
                        visible: parent.adds > 0
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "-" + parent.dels
                        font.family: Theme.font
                        font.pixelSize: 9
                        font.bold: true
                        color: Theme.danger
                        visible: parent.dels > 0
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    visible: parent.bashOut === null && (parent.fpath !== "" || parent.adds > 0 || parent.dels > 0)
                    onClicked: {
                        let diffText = parent.lastPayload.diff || ("--- " + parent.fpath + "\n+++ " + parent.fpath + "\n@@ -1,4 +1,6 @@\n+ // Modificaciones registradas en la isla\n")
                        diffViewer.diffText = diffText
                        diffViewer.filePath = parent.fpath
                        splitRoot.showDiff = true
                    }
                }
            }

            // Fila 4: Previsualización de Código en vivo (Live Code Preview al pasar el cursor)
            Rectangle {
                width: parent.width
                height: 18
                radius: 3
                color: codeHoverM.containsMouse ? "#112213" : "#0a140b"
                border.color: codeHoverM.containsMouse ? Theme.accent : Theme.separator
                border.width: 1
                visible: AgentBridge.liveCodeSnippet !== null

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 6

                    Text {
                        text: "✎"
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: {
                            let snip = AgentBridge.liveCodeSnippet
                            if (!snip) return ""
                            let fname = snip.file_path ? snip.file_path.split("/").pop() : "código"
                            let l = snip.new_string ? snip.new_string.split("\n")[0] : (snip.old_string ? snip.old_string.split("\n")[0] : "")
                            return fname + (l ? (" · " + l.trim()) : "")
                        }
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: codeHoverM.containsMouse ? Theme.accent : Theme.text
                        elide: Text.ElideMiddle
                        width: parent.width - 40
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "IDE 󰁕"
                        font.family: Theme.font
                        font.pixelSize: 7
                        font.bold: true
                        color: codeHoverM.containsMouse ? Theme.accent : Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    id: codeHoverM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Fsm.ideViewExpanded = true
                    }
                }
            }
        }

        // Línea vertical divisoria (1px solid #1e2e1f §6.4)
        Rectangle {
            width: 1
            height: parent.height
            color: Theme.separator
        }

        // Grid 2x2 de píldoras tácticas
        Grid {
            width: 218
            height: parent.height
            columns: 2
            spacing: 6

            // 1. PÍLDORA GIT STATUS
            Rectangle {
                width: 106
                height: 46
                radius: 6
                color: Theme.surface
                border.color: splitRoot.gitDirty > 0 ? Theme.amber : Theme.separator
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 3

                    Row {
                        spacing: 4
                        Text { text: "󰘬"; font.family: Theme.font; font.pixelSize: 8; color: Theme.accent }
                        Text { text: "GIT REPO"; font.family: Theme.font; font.pixelSize: 8; font.bold: true; color: Theme.muted }
                    }

                    Text {
                        text: splitRoot.gitBranch
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: true
                        color: Theme.text
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Row {
                        spacing: 4
                        Text {
                            text: splitRoot.gitDirty > 0 ? (splitRoot.gitDirty + " dirty") : "clean ✓"
                            font.family: Theme.font
                            font.pixelSize: 7
                            font.bold: true
                            color: splitRoot.gitDirty > 0 ? Theme.amber : Theme.accent
                        }
                        Text {
                            text: "· " + (AgentBridge.filesModified.length > 0 ? (AgentBridge.filesModified.length + " mod") : "sync")
                            font.family: Theme.font
                            font.pixelSize: 7
                            color: Theme.muted
                        }
                    }
                }
            }

            // 2. PÍLDORA SPOTIFY CON CONTROLES TÁCTICOS
            Rectangle {
                width: 106
                height: 46
                radius: 6
                color: Theme.surface
                border.color: Theme.separator
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 2

                    Row {
                        spacing: 4
                        Text { text: "󰓇"; font.family: Theme.font; font.pixelSize: 8; color: Theme.accent }
                        Text { text: "MEDIA"; font.family: Theme.font; font.pixelSize: 8; font.bold: true; color: Theme.muted }
                    }

                    Text {
                        text: splitRoot.activePlayer && splitRoot.activePlayer.trackTitle ? (splitRoot.activePlayer.trackArtist ? (splitRoot.activePlayer.trackArtist + " - " + splitRoot.activePlayer.trackTitle) : splitRoot.activePlayer.trackTitle) : "Offline"
                        font.family: Theme.font
                        font.pixelSize: 7
                        color: splitRoot.activePlayer ? Theme.text : Theme.muted
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 12

                        Text {
                            text: "󰒮"
                            font.family: Theme.font
                            font.pixelSize: 9
                            color: prevM.containsMouse ? Theme.accent : Theme.muted
                            MouseArea {
                                id: prevM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (splitRoot.activePlayer) splitRoot.activePlayer.previous()
                            }
                        }

                        Text {
                            text: (splitRoot.activePlayer && splitRoot.activePlayer.playbackState === MprisPlaybackState.Playing) ? "󰏤" : "󰐊"
                            font.family: Theme.font
                            font.pixelSize: 9
                            color: playM.containsMouse ? Theme.accent : Theme.text
                            MouseArea {
                                id: playM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (splitRoot.activePlayer) splitRoot.activePlayer.togglePlaying()
                            }
                        }

                        Text {
                            text: "󰒭"
                            font.family: Theme.font
                            font.pixelSize: 9
                            color: nextM.containsMouse ? Theme.accent : Theme.muted
                            MouseArea {
                                id: nextM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (splitRoot.activePlayer) splitRoot.activePlayer.next()
                            }
                        }
                    }
                }
            }

            // 3. PÍLDORA CUOTA DE AGENTE / TOKENS 5H
            Rectangle {
                width: 106
                height: 46
                radius: 6
                color: Theme.surface
                border.color: Theme.separator
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 3

                    Row {
                        spacing: 4
                        Text { text: "󰚩"; font.family: Theme.font; font.pixelSize: 8; color: Theme.accent }
                        Text {
                            text: (AgentBridge.currentAgent ? AgentBridge.currentAgent.toUpperCase() : "CLAUDE")
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: true
                            color: Theme.muted
                        }
                    }

                    Text {
                        text: "5H QUOTA"
                        font.family: Theme.font
                        font.pixelSize: 7
                        font.bold: true
                        color: Theme.accent
                    }

                    Row {
                        spacing: 4

                        SegBar {
                            value: 0.58
                            segments: 4
                            blockWidth: 8
                            blockHeight: 6
                            activeColor: Theme.accent
                        }

                        Text {
                            text: "58%"
                            font.family: Theme.font
                            font.pixelSize: 7
                            font.bold: true
                            color: Theme.muted
                        }
                    }
                }
            }

            // 4. PÍLDORA FOCO A TERMINAL KITTY
            Rectangle {
                width: 106
                height: 46
                radius: 6
                color: focusMouse.containsMouse ? "#112213" : Theme.surface
                border.color: focusMouse.containsMouse ? Theme.accent : Theme.separator
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 3

                    Row {
                        spacing: 4
                        Text { text: "󰆍"; font.family: Theme.font; font.pixelSize: 8; color: Theme.accent }
                        Text { text: "TERMINAL"; font.family: Theme.font; font.pixelSize: 8; font.bold: true; color: Theme.muted }
                    }

                    Rectangle {
                        width: parent.width
                        height: 18
                        radius: 2
                        color: focusMouse.containsMouse ? Theme.accent : "#081109"
                        border.color: Theme.accent
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "FOCUS KITTY 󰁕"
                            font.family: Theme.font
                            font.pixelSize: 7
                            font.bold: true
                            color: focusMouse.containsMouse ? Theme.bg : Theme.accent
                        }
                    }
                }

                MouseArea {
                    id: focusMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AgentBridge.terminal()
                }
            }
        }
    }

    // Visor de Diffs embebido
    DiffView {
        id: diffViewer
        anchors.fill: parent
        visible: splitRoot.showDiff
        onCloseRequested: splitRoot.showDiff = false
    }
}
