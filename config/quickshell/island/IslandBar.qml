import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import ".."
import "."

Item {
    id: islandBarRoot
    height: 26
    implicitHeight: 26
    clip: true

    signal clicked()
    property bool dashboardOpen: hangingIsland.dashboardVisible
    property string activeTab: "dash"
    signal tabSelected(string tabKey)

    readonly property bool isOpen: (hangingIsland.stateName === "EXPANDED_HUD" || hangingIsland.stateName === "DASHBOARD" || hangingIsland.stateName === "EXPANDED_SPLIT") && hangingIsland.notchHeight > 30

    Process {
        id: muteToggleProc
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
    }

    readonly property bool isHovered: barHoverHandler.hovered || barMouseArea.containsMouse
    readonly property bool agentBusy: AgentBridge.isAgentWorking
    readonly property int unreadCount: Notifs.unreadCount

    function isSpotify(player) {
        if (!player) return false
        let id = String(player.identity || "").toLowerCase()
        let de = String(player.desktopEntry || "").toLowerCase()
        return id.includes("spotify") || de.includes("spotify")
    }

    readonly property var activePlayer: {
        if (!Mpris.players || !Mpris.players.values) return null
        return Mpris.players.values.find(p => p && islandBarRoot.isSpotify(p) && p.playbackState === MprisPlaybackState.Playing)
            || Mpris.players.values.find(p => p && islandBarRoot.isSpotify(p) && p.trackTitle && p.trackTitle.length > 0)
            || null
    }

    readonly property bool isPlaying: activePlayer ? (activePlayer.playbackState === MprisPlaybackState.Playing) : false
    readonly property string mediaDisplay: {
        if (!activePlayer) return ""
        let artist = activePlayer.trackArtist || (activePlayer.trackArtists && activePlayer.trackArtists.length > 0 ? activePlayer.trackArtists[0] : "")
        let title = activePlayer.trackTitle || ""
        if (artist && title) return artist + " - " + title
        return title || artist || ""
    }

    // HoverHandler para gestión unificada del hover en Fsm
    HoverHandler {
        id: barHoverHandler
        onHoveredChanged: {
            if (!islandBarRoot.dashboardOpen) {
                Fsm.setBarHovered(hovered)
            }
        }
    }

    // Fila izquierda: Ojo + Verbo y objetivo (solo en reposo)
    Row {
        id: leftRow
        visible: !islandBarRoot.isOpen
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: rightRow.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Eye {
            id: eyeIcon
            width: 18
            height: 18
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            id: labelText
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSm
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            width: Math.min(implicitWidth, parent.width - 26)

            text: {
                if (islandBarRoot.agentBusy) {
                    let tLower = (AgentBridge.currentTool || "").toLowerCase()
                    let target = AgentBridge.currentTarget || ""
                    let displayTarget = target
                    if (displayTarget.includes("/")) {
                        displayTarget = displayTarget.split("/").pop()
                    }

                    if (tLower.includes("bash") || tLower.includes("run") || tLower.includes("command")) {
                        return "Ejecutando" + (target ? (": " + target) : "...")
                    }
                    if (tLower.includes("edit") || tLower.includes("replace") || tLower.includes("patch")) {
                        return "Editando" + (displayTarget ? (": " + displayTarget) : "...")
                    }
                    if (tLower.includes("write") || tLower.includes("create")) {
                        return "Creando" + (displayTarget ? (": " + displayTarget) : "...")
                    }
                    if (tLower.includes("read") || tLower.includes("view") || tLower.includes("inspect")) {
                        return "Leyendo" + (displayTarget ? (": " + displayTarget) : "...")
                    }
                    if (tLower.includes("grep") || tLower.includes("search") || tLower.includes("find")) {
                        return "Buscando" + (target ? (": " + target) : "...")
                    }
                    if (tLower.includes("list") || tLower.includes("dir")) {
                        return "Listando" + (displayTarget ? (": " + displayTarget) : "...")
                    }
                    if (tLower.includes("ask") || tLower.includes("question")) {
                        return "Pregunta pendiente..."
                    }
                    if (tLower.includes("inference") || tLower.includes("think") || (!tLower && !target)) {
                        return "Pensando..."
                    }
                    if (displayTarget) {
                        return displayTarget
                    }
                    return "Procesando..."
                }
                if (islandBarRoot.unreadCount > 0) {
                    return islandBarRoot.unreadCount + " notif. pendientes"
                }
                if (islandBarRoot.mediaDisplay !== "") {
                    return islandBarRoot.mediaDisplay
                }
                return islandBarRoot.isHovered ? "POM-2 // DASHBOARD" : "POM-2 // HUD"
            }

            color: {
                if (islandBarRoot.agentBusy) return Theme.accent
                if (islandBarRoot.unreadCount > 0) return Theme.amber
                if (islandBarRoot.isHovered || islandBarRoot.dashboardOpen || islandBarRoot.isPlaying) return Theme.accent
                return Theme.text
            }

            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }

    // Fila derecha: Píldora de estado (Spotify / Notifs) + Micro-Matriz 2x2 (solo en reposo)
    Row {
        id: rightRow
        visible: !islandBarRoot.isOpen
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        // Píldora Spotify compacta (si reproduce y no está ya en el texto principal)
        Row {
            visible: islandBarRoot.isPlaying && islandBarRoot.agentBusy
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter

            Text {
                text: "󰓇"
                font.family: Theme.font
                font.pixelSize: 10
                color: Theme.accent
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: {
                    let s = islandBarRoot.mediaDisplay
                    return s.length > 16 ? s.substring(0, 14) + ".." : s
                }
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSm
                color: Theme.muted
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Píldora Notificaciones
        Row {
            visible: islandBarRoot.unreadCount > 0 && islandBarRoot.agentBusy
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter

            Text {
                text: "󰂚 " + islandBarRoot.unreadCount
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSm
                font.bold: true
                color: Theme.amber
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Micro-Matriz 2x2 táctica POM-2 (§14.2)
        Grid {
            columns: 2
            rows: 2
            spacing: 2
            width: 10
            height: 10
            anchors.verticalCenter: parent.verticalCenter

            // Bloque 1: Spotify / Medios
            Rectangle {
                width: 4; height: 4; radius: 0
                color: islandBarRoot.isPlaying ? Theme.accent : Theme.separator
            }
            // Bloque 2: Agente / Permisos
            Rectangle {
                width: 4; height: 4; radius: 0
                color: {
                    if (AgentBridge.currentRequest !== null) return Theme.amber
                    if (AgentBridge.isAgentWorking) return Theme.accent
                    return Theme.separator
                }
            }
            // Bloque 3: Notificaciones
            Rectangle {
                width: 4; height: 4; radius: 0
                color: islandBarRoot.unreadCount > 0 ? Theme.amber : Theme.separator
            }
            // Bloque 4: Sistema activo
            Rectangle {
                width: 4; height: 4; radius: 0
                color: Theme.accent
            }
        }
    }

    // ── Fila de Navegación Abierta (sustituye al texto en reposo) ─────────────
    Row {
        id: navTabsRow
        visible: islandBarRoot.isOpen
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: [
                { key: "dash",   label: "01 // DASH" },
                { key: "code",   label: "02 // CODE" },
                { key: "perf",   label: "03 // PERF" },
                { key: "media",  label: "04 // MEDIA" },
                { key: "notifs", label: "05 // NOTIF" },
                { key: "pwr",    label: "06 // PWR" }
            ]

            Rectangle {
                id: tabBtn
                required property var modelData
                readonly property bool isActive: islandBarRoot.activeTab === modelData.key
                readonly property bool isHover: tabBtnMouse.containsMouse

                width: tabBtnLabel.implicitWidth + 14
                height: 20
                radius: 0
                color: isActive ? "#112213" : (isHover ? Theme.surfaceSubtle : "transparent")
                border.color: isActive ? Theme.accent : (isHover ? Theme.separator : "transparent")
                border.width: 1

                Text {
                    id: tabBtnLabel
                    anchors.centerIn: parent
                    text: tabBtn.modelData.label
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: tabBtn.isActive
                    color: tabBtn.isActive ? Theme.accent : (tabBtn.isHover ? Theme.text : Theme.muted)
                }

                // Línea inferior activa
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: tabBtn.isActive ? parent.width - 2 : 0
                    height: 2
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: 150 } }
                }

                MouseArea {
                    id: tabBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: islandBarRoot.tabSelected(tabBtn.modelData.key)
                }
            }
        }
    }

    // Controles rápidos derechos en modo abierto
    Row {
        id: navRightRow
        visible: islandBarRoot.isOpen
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        // Silenciador rápido de audio
        Rectangle {
            width: 24
            height: 20
            radius: 0
            color: muteQuickMouse.containsMouse ? Theme.surface : "transparent"
            border.color: muteQuickMouse.containsMouse ? Theme.accent : Theme.separator
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: "󰕾"
                font.family: Theme.font
                font.pixelSize: 10
                color: muteQuickMouse.containsMouse ? Theme.accent : Theme.muted
            }

            MouseArea {
                id: muteQuickMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: muteToggleProc.running = true
            }
        }

        // Minimizar / Cerrar
        Rectangle {
            width: 24
            height: 20
            radius: 0
            color: closeQuickMouse.containsMouse ? "#2b1010" : "transparent"
            border.color: closeQuickMouse.containsMouse ? Theme.danger : Theme.separator
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: "󰅂"
                font.family: Theme.font
                font.pixelSize: 11
                color: closeQuickMouse.containsMouse ? Theme.danger : Theme.muted
            }

            MouseArea {
                id: closeQuickMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Fsm.cancelHover()
                    hangingIsland.dashboardVisible = false
                }
            }
        }
    }

    DropArea {
        anchors.fill: parent
        onEntered: (drag) => {
            if (drag.hasUrls) drag.accept()
        }
        onDropped: (drop) => {
            if (drop.hasUrls && drop.urls.length > 0) {
                let u = drop.urls[0]
                let path = u.toString().replace(/^file:\/\//, "")
                AgentBridge.droppedFile = { path: path }
            }
        }
    }

    // MouseArea principal: clic abre el Dashboard completo (solo cuando no está abierto)
    MouseArea {
        id: barMouseArea
        anchors.fill: parent
        enabled: !islandBarRoot.isOpen
        hoverEnabled: true
        z: -1
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Fsm.cancelHover()
            hangingIsland.toggleDashboard()
        }
    }
}
