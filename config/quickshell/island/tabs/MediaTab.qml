import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../.."
import "../../components"

Item {
    id: mediaTabRoot
    anchors.fill: parent

    function isSpotify(p) {
        if (!p) return false
        let id = String(p.identity || "").toLowerCase()
        let de = String(p.desktopEntry || "").toLowerCase()
        return id.includes("spotify") || de.includes("spotify")
    }

    readonly property var activePlayer: {
        if (!Mpris.players || !Mpris.players.values) return null
        return Mpris.players.values.find(p => p && mediaTabRoot.isSpotify(p) && p.playbackState === MprisPlaybackState.Playing)
            || Mpris.players.values.find(p => p && mediaTabRoot.isSpotify(p) && p.trackTitle && p.trackTitle.length > 0)
            || null
    }

    property bool mediaActive: false
    property string mediaTitle: "SIN REPRODUCCIÓN"
    property string mediaArtist: "MPRIS2 // STANDBY"
    property string mediaAlbum: ""
    property string mediaStatus: "Stopped"
    property real mediaProgress: 0.0
    property string mediaPosStr: "0:00"
    property string mediaLengthStr: "0:00"
    property int mediaLengthSec: 0
    property int mediaPosSec: 0
    property string mediaArtUrl: ""
    property var cavaValues: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

    Process { id: launchProc }
    Process { id: seekProc }
    Process { id: mediaCmdProc }

    readonly property string popupsDir: Qt.resolvedUrl("../../modules/popups").toString().replace(/^file:\/\//, "")

    Process {
        id: mediaProc
        command: [mediaTabRoot.popupsDir + "/media_telemetry.py"]
        stdout: StdioCollector { id: mediaCollector }
        onExited: {
            try {
                let data = JSON.parse(mediaCollector.text.trim())
                mediaTabRoot.mediaActive = !!data.active
                mediaTabRoot.mediaTitle = data.title || "SIN REPRODUCCIÓN"
                mediaTabRoot.mediaArtist = data.artist || "MPRIS2 // STANDBY"
                mediaTabRoot.mediaAlbum = data.album || ""
                mediaTabRoot.mediaStatus = data.status || "Stopped"
                mediaTabRoot.mediaProgress = data.progress || 0.0
                mediaTabRoot.mediaPosStr = data.pos_str || "0:00"
                mediaTabRoot.mediaLengthStr = data.length_str || "0:00"
                mediaTabRoot.mediaLengthSec = data.length_sec || 0
                mediaTabRoot.mediaPosSec = data.pos_sec || 0
                mediaTabRoot.mediaArtUrl = data.art_url || ""
            } catch (e) {}
        }
    }

    Process {
        id: cavaProc
        command: [Quickshell.env("HOME") + "/.local/bin/cava", "-p", mediaTabRoot.popupsDir + "/cava.conf"]
        running: mediaTabRoot.visible
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (data) => {
                let parts = data.trim().split(";").filter(s => s !== "").map(Number)
                if (parts.length > 0) {
                    mediaTabRoot.cavaValues = parts
                }
            }
        }
    }

    Timer {
        id: mediaTimer
        interval: 1000
        running: mediaTabRoot.visible
        repeat: true
        onTriggered: {
            if (!mediaProc.running) mediaProc.running = true
        }
    }

    Timer {
        id: mediaFastRefreshTimer
        interval: 250
        running: false
        repeat: false
        onTriggered: {
            if (!mediaProc.running) mediaProc.running = true
        }
    }

    Row {
        id: mediaMainRow
        anchors.fill: parent
        anchors.margins: 12
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        spacing: 14

        // ── Columna 1: PISTA Y CONTROLES (270 px) ───────────────────────────
        Column {
            id: mediaCol1
            width: 270
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            // Header status tag
            Text {
                text: mediaTabRoot.mediaActive ? ((mediaTabRoot.mediaStatus === "Playing" || (mediaTabRoot.activePlayer && mediaTabRoot.activePlayer.playbackState === MprisPlaybackState.Playing)) ? "[MEDIA // SPOTIFY_LIVE]" : "[MEDIA // PAUSED]") : "[MEDIA // STANDBY]"
                font.family: Theme.font
                font.pixelSize: 8
                font.bold: true
                color: mediaTabRoot.mediaActive ? Theme.accent : Theme.muted
            }

            // Fila Carátula + Metadatos
            Row {
                width: parent.width
                spacing: 10

                // Carátula táctica 46x46
                Rectangle {
                    width: 46
                    height: 46
                    radius: 0
                    color: "#081109"
                    border.color: mediaTabRoot.mediaActive ? Theme.border : Theme.separator
                    border.width: 1
                    clip: true

                    // Esquinas tácticas POM-2
                    Rectangle { width: 3; height: 1; color: Theme.accent; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 1; height: 3; color: Theme.accent; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 3; height: 1; color: Theme.accent; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 1; height: 3; color: Theme.accent; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 3; height: 1; color: Theme.accent; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 1; height: 3; color: Theme.accent; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 3; height: 1; color: Theme.accent; anchors.bottom: parent.bottom; anchors.right: parent.right }
                    Rectangle { width: 1; height: 3; color: Theme.accent; anchors.bottom: parent.bottom; anchors.right: parent.right }

                    Image {
                        id: albumArtImg
                        anchors.fill: parent
                        anchors.margins: 1
                        source: mediaTabRoot.mediaArtUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: mediaTabRoot.mediaActive && mediaTabRoot.mediaArtUrl !== "" && status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰓇"
                        font.family: Theme.font
                        font.pixelSize: 20
                        color: mediaTabRoot.mediaActive ? Theme.accent : Theme.muted
                        visible: !albumArtImg.visible
                    }
                }

                // Textos de pista y botón si standby
                Column {
                    width: parent.width - 56
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        text: mediaTabRoot.mediaTitle
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.text
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Text {
                        text: mediaTabRoot.mediaArtist + (mediaTabRoot.mediaAlbum ? " · " + mediaTabRoot.mediaAlbum : "")
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.muted
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Rectangle {
                        visible: !mediaTabRoot.mediaActive
                        width: 120
                        height: 20
                        radius: 0
                        color: launchMouse.containsMouse ? "#112213" : "#081109"
                        border.color: launchMouse.containsMouse ? Theme.accent : Theme.border
                        border.width: 1

                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: "󰓇"
                                font.family: Theme.font
                                font.pixelSize: 10
                                color: Theme.accent
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: "ABRIR SPOTIFY"
                                font.family: Theme.font
                                font.pixelSize: 7
                                font.bold: true
                                color: launchMouse.containsMouse ? Theme.accent : Theme.text
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: launchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                launchProc.exec(["hyprctl", "dispatch", "exec", "spotify-launcher"])
                                mediaFastRefreshTimer.restart()
                            }
                        }
                    }
                }
            }

            // Fila Botones de reproducción Prev / Play-Pause / Next
            Row {
                spacing: 8

                // [ 󰒮 PREV ]
                Rectangle {
                    width: 44
                    height: 22
                    radius: 0
                    color: prevMouse.containsMouse ? "#112213" : "#081109"
                    border.color: prevMouse.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰒮"
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: prevMouse.containsMouse ? Theme.accent : Theme.text
                    }

                    MouseArea {
                        id: prevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (mediaTabRoot.activePlayer && mediaTabRoot.activePlayer.canGoPrevious) {
                                mediaTabRoot.activePlayer.previous()
                            } else {
                                mediaCmdProc.exec(["playerctl", "--player=spotify", "previous"])
                            }
                            mediaFastRefreshTimer.restart()
                        }
                    }
                }

                // [ 󰏤 / 󰐊 PLAY/PAUSE ]
                Rectangle {
                    width: 56
                    height: 22
                    radius: 0
                    color: playMouse.containsMouse ? "#18301b" : "#112213"
                    border.color: playMouse.containsMouse ? Theme.accent : Theme.border
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: ((mediaTabRoot.mediaStatus === "Playing") || (mediaTabRoot.activePlayer && mediaTabRoot.activePlayer.playbackState === MprisPlaybackState.Playing)) ? "󰏤" : "󰐊"
                        font.family: Theme.font
                        font.pixelSize: 12
                        color: Theme.accent
                    }

                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (mediaTabRoot.activePlayer && mediaTabRoot.activePlayer.canTogglePlaying) {
                                mediaTabRoot.activePlayer.togglePlaying()
                            } else {
                                mediaCmdProc.exec(["playerctl", "--player=spotify", "play-pause"])
                            }
                            mediaTabRoot.mediaStatus = (mediaTabRoot.mediaStatus === "Playing") ? "Paused" : "Playing"
                            mediaFastRefreshTimer.restart()
                        }
                    }
                }

                // [ 󰒭 NEXT ]
                Rectangle {
                    width: 44
                    height: 22
                    radius: 0
                    color: nextMouse.containsMouse ? "#112213" : "#081109"
                    border.color: nextMouse.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰒭"
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: nextMouse.containsMouse ? Theme.accent : Theme.text
                    }

                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (mediaTabRoot.activePlayer && mediaTabRoot.activePlayer.canGoNext) {
                                mediaTabRoot.activePlayer.next()
                            } else {
                                mediaCmdProc.exec(["playerctl", "--player=spotify", "next"])
                            }
                            mediaFastRefreshTimer.restart()
                        }
                    }
                }
            }
        }

        // Separador vertical táctico
        Rectangle {
            width: 1
            height: parent.height - 4
            color: Theme.separator
            anchors.verticalCenter: parent.verticalCenter
        }

        // ── Columna 2: ESPECTRO CAVA Y SEEKBAR ────────────────────────────────
        Column {
            id: mediaCol2
            width: mediaMainRow.width - mediaCol1.width - (2 * mediaMainRow.spacing) - 1
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            // Espectro CAVA retro táctico (56 px)
            TacticalSpectrum {
                id: spectrumView
                width: parent.width
                height: 56
                active: mediaTabRoot.mediaActive && ((mediaTabRoot.mediaStatus === "Playing") || (mediaTabRoot.activePlayer && mediaTabRoot.activePlayer.playbackState === MprisPlaybackState.Playing))
                values: mediaTabRoot.cavaValues
            }

            // Seek Bar segmentada táctica
            Column {
                width: parent.width
                spacing: 3

                Item {
                    width: parent.width
                    height: 12

                    Row {
                        id: progRow
                        anchors.centerIn: parent
                        spacing: 2
                        Repeater {
                            model: 24
                            Rectangle {
                                width: Math.floor((progRow.parent.width - 23 * 2) / 24)
                                height: 4
                                radius: 0
                                readonly property bool filled: mediaTabRoot.mediaActive && (index / 24.0 <= mediaTabRoot.mediaProgress)
                                color: filled ? Theme.accent : "#0e1a10"
                                border.color: filled ? Theme.border : "#132416"
                                border.width: 1
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: mediaTabRoot.mediaActive ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: (mouse) => {
                            if (mediaTabRoot.mediaActive && mediaTabRoot.mediaLengthSec > 0) {
                                let frac = Math.max(0.0, Math.min(1.0, mouse.x / width))
                                let targetSec = (frac * mediaTabRoot.mediaLengthSec).toFixed(1)
                                seekProc.exec(["playerctl", "--player=spotify", "position", targetSec])
                                mediaTabRoot.mediaProgress = frac
                                mediaFastRefreshTimer.restart()
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: 10
                    visible: mediaTabRoot.mediaActive

                    Text {
                        anchors.left: parent.left
                        text: mediaTabRoot.mediaPosStr
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.muted
                    }
                    Text {
                        anchors.right: parent.right
                        text: mediaTabRoot.mediaLengthStr
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.muted
                    }
                }
            }
        }
    }
}
