import QtQuick
import Quickshell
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

    property bool cycleMedia: false

    Timer {
        id: cycleTimer
        interval: 4000
        running: islandBarRoot.mediaDisplay !== "" && islandBarRoot.agentBusy
        repeat: true
        onTriggered: islandBarRoot.cycleMedia = !islandBarRoot.cycleMedia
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

    Row {
        id: contentRow
        anchors.centerIn: parent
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
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            width: Math.min(implicitWidth, Math.max(300, islandBarRoot.width - 120))

            text: {
                if (islandBarRoot.agentBusy) {
                    if (islandBarRoot.cycleMedia && islandBarRoot.mediaDisplay !== "") {
                        return islandBarRoot.mediaDisplay
                    }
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
                if (islandBarRoot.mediaDisplay !== "") {
                    return islandBarRoot.mediaDisplay
                }
                if (islandBarRoot.unreadCount > 0) {
                    return islandBarRoot.unreadCount + " no leídas"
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

        Row {
            visible: islandBarRoot.unreadCount > 0
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter

            Text {
                text: "|"
                font.family: Theme.font
                font.pixelSize: 10
                font.bold: true
                color: Theme.separator
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: "󰂚 " + islandBarRoot.unreadCount
                font.family: Theme.font
                font.pixelSize: 10
                font.bold: true
                color: Theme.amber
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Micro-Matriz 2x2 táctica (§14.2)
        Grid {
            columns: 2
            rows: 2
            spacing: 2
            width: 10
            height: 10
            anchors.verticalCenter: parent.verticalCenter

            // Bloque 1: Spotify / Medios
            Rectangle {
                width: 4; height: 4; radius: 1
                color: islandBarRoot.isPlaying ? Theme.accent : "#223525"
            }
            // Bloque 2: Agente / Permisos
            Rectangle {
                width: 4; height: 4; radius: 1
                color: {
                    if (AgentBridge.currentRequest !== null) return Theme.amber
                    if (AgentBridge.isAgentWorking) return Theme.accent
                    return "#223525"
                }
            }
            // Bloque 3: Notificaciones
            Rectangle {
                width: 4; height: 4; radius: 1
                color: islandBarRoot.unreadCount > 0 ? Theme.amber : "#223525"
            }
            // Bloque 4: Sistema activo
            Rectangle {
                width: 4; height: 4; radius: 1
                color: Theme.accent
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

    // MouseArea principal: clic abre el Dashboard completo
    MouseArea {
        id: barMouseArea
        anchors.fill: parent
        hoverEnabled: true
        z: -1
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Fsm.cancelHover()
            hangingIsland.toggleDashboard()
        }
    }
}
