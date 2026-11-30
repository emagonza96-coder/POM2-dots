import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Shapes
import ".."

PanelWindow {
    id: islandWindow
    implicitWidth: 960
    implicitHeight: 480
    anchors.top: true
    margins.top: 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay

    WlrLayershell.keyboardFocus: (dashboardVisible || islandWindow.stateName === "EXPANDED_PERMISSION" || islandWindow.stateName === "EXPANDED_QUESTION" || islandWindow.stateName === "NOTIF_POPUP" || islandWindow.stateName === "EXPANDED_CHAT" || islandWindow.stateName === "EXPANDED_DROP" || islandWindow.stateName === "EXPANDED_DIFF_PREVIEW" || islandWindow.stateName === "EXPANDED_IDE_VIEW" || islandWindow.stateName === "COMPACT_CODE_TICKER" || islandWindow.stateName === "EXPANDED_HUD") ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property alias notchHeight: shell.height
    readonly property alias currentShellWidth: shell.width

    property bool dashboardVisible: false
    property string activeTab: "dash"

    property string stateName: {
        let q = AgentBridge.currentQuestion
        let req = AgentBridge.currentRequest
        let np = Notifs.activePopup
        let hov = Fsm.isHovered
        let drop = AgentBridge.droppedFile
        let stop = AgentBridge.lastStoppedSession
        let chat = Fsm.chatOpen || AgentBridge.isChatStreaming
        let diff = Fsm.showDiffPreview
        let ide = Fsm.ideViewExpanded
        let dash = islandWindow.dashboardVisible

        if (q !== null) return "EXPANDED_QUESTION"
        if (diff) return "EXPANDED_DIFF_PREVIEW"
        if (req !== null) return "EXPANDED_PERMISSION"
        if (np !== null && np.urgency === NotificationUrgency.Critical) return "NOTIF_POPUP"
        if (ide) return "EXPANDED_IDE_VIEW"
        if (np !== null) return "NOTIF_POPUP"
        if (dash || hov) return "EXPANDED_HUD"
        if (drop !== null) return "EXPANDED_DROP"
        if (chat) return "EXPANDED_CHAT"
        if (stop !== null) return "SUMMARY_STOP"
        return "COMPACT"
    }

    function toggleDashboard() {
        dashboardVisible = !dashboardVisible
    }

    readonly property bool hudActive: islandWindow.stateName === "EXPANDED_HUD"
        || islandWindow.stateName === "DASHBOARD"
        || islandWindow.stateName === "EXPANDED_SPLIT"
        || islandWindow.stateName === "EXPANDED_SPLIT_ACTIVITY"

    readonly property var cardSources: ({
        "NOTIF_POPUP": "NotifPopup.qml",
        "EXPANDED_PERMISSION": "PermissionCard.qml",
        "EXPANDED_DIFF_PREVIEW": "DiffPreviewCard.qml",
        "EXPANDED_QUESTION": "QuestionCard.qml",
        "EXPANDED_DROP": "DropCard.qml",
        "EXPANDED_CHAT": "ChatCard.qml",
        "COMPACT_CODE_TICKER": "CodeTickerCard.qml",
        "EXPANDED_IDE_VIEW": "IdeInspectorCard.qml",
        "SUMMARY_STOP": "SummaryCard.qml"
    })

    readonly property var hudTabSources: ({
        "dash": "tabs/HudDashTab.qml",
        "code": "tabs/HudCodeTab.qml",
        "perf": "tabs/HudPerfTab.qml",
        "pwr": "tabs/HudPwrTab.qml",
        "media": "tabs/MediaTab.qml",
        "notifs": "tabs/NotifsTab.qml",
        "chat": "ChatCard.qml"
    })

    readonly property string activeCardSource: cardSources[stateName] || ""
    readonly property string activeHudTabSource: hudTabSources[activeTab] || ""

    readonly property bool hasActivity: {
        if (dashboardVisible) return true
        if (stateName !== "COMPACT") return true
        if (AgentBridge.isAgentWorking) return true
        if (AgentBridge.currentRequest !== null) return true
        if (AgentBridge.lastStoppedSession !== null) return true
        if (Notifs.unreadCount > 0) return true
        if (mediaDisplay !== "") return true
        if (Fsm.isHovered) return true
        return false
    }

    mask: Region { item: (shell.height > 0) ? shell : null }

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

    HyprlandFocusGrab {
        id: focusGrab
        active: islandWindow.dashboardVisible
        windows: [islandWindow]
        onCleared: islandWindow.dashboardVisible = false
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            if (islandWindow.dashboardVisible) islandWindow.dashboardVisible = false
        }
    }

    IpcHandler {
        target: "island"

        function toggle() {
            islandWindow.toggleDashboard()
        }

        function dashboard() {
            islandWindow.dashboardVisible = true
        }

        function compact() {
            islandWindow.dashboardVisible = false
        }

        function dismiss() {
            if (islandWindow.dashboardVisible) {
                islandWindow.dashboardVisible = false
            } else if (Notifs.activePopup !== null) {
                Notifs.dismissActivePopup()
            } else if (AgentBridge.lastStoppedSession !== null) {
                AgentBridge.dismissSummary()
            }
        }

        function allow() {
            AgentBridge.allow()
        }

        function deny() {
            AgentBridge.deny()
        }

        function always() {
            AgentBridge.always()
        }
    }

    function isSpotify(p) {
        if (!p) return false
        let id = String(p.identity || "").toLowerCase()
        let de = String(p.desktopEntry || "").toLowerCase()
        return id.includes("spotify") || de.includes("spotify")
    }

    readonly property var activePlayer: {
        if (!Mpris.players || !Mpris.players.values) return null
        return Mpris.players.values.find(p => p && islandWindow.isSpotify(p) && p.playbackState === MprisPlaybackState.Playing)
            || Mpris.players.values.find(p => p && islandWindow.isSpotify(p) && p.trackTitle && p.trackTitle.length > 0)
            || null
    }

    readonly property string mediaDisplay: {
        if (!activePlayer) return ""
        let art = activePlayer.trackArtist || (activePlayer.trackArtists && activePlayer.trackArtists.length > 0 ? activePlayer.trackArtists[0] : "")
        let tit = activePlayer.trackTitle || ""
        if (art && tit) return art + " - " + tit
        return tit || art || ""
    }

    Item {
        id: shell
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        visible: shell.height > 0

        focus: islandWindow.dashboardVisible
        Keys.onEscapePressed: islandWindow.dashboardVisible = false

        width: States.widthFor(islandWindow.stateName, islandWindow.activeTab, AgentBridge.currentRequest, AgentBridge.currentQuestion)
        height: States.heightFor(islandWindow.stateName, islandWindow.activeTab, AgentBridge.currentRequest, AgentBridge.currentQuestion)

        Behavior on width {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }
        Behavior on height {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }

        readonly property color borderColor: States.borderFor(islandWindow.stateName)

        // 1. Polígono de 6 puntos biselado a 45° con relleno y contorno táctico
        Shape {
            id: notchShape
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4

            // Relleno sólido
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: Theme.surfaceSubtle

                startX: 0; startY: 0
                PathLine { x: notchShape.width; y: 0 }
                PathLine { x: notchShape.width; y: Math.max(0, notchShape.height - 10) }
                PathLine { x: Math.max(0, notchShape.width - 10); y: notchShape.height }
                PathLine { x: 10; y: notchShape.height }
                PathLine { x: 0; y: Math.max(0, notchShape.height - 10) }
                PathLine { x: 0; y: 0 }
            }

            // Trazo táctico de 1px (abierto arriba en y=0, fusionado con el marco)
            ShapePath {
                strokeWidth: 1
                strokeColor: shell.borderColor
                fillColor: "transparent"
                capStyle: ShapePath.SquareCap
                joinStyle: ShapePath.MiterJoin

                startX: 0; startY: 0
                PathLine { x: 0; y: Math.max(0, notchShape.height - 10) }
                PathLine { x: 10; y: notchShape.height }
                PathLine { x: Math.max(0, notchShape.width - 10); y: notchShape.height }
                PathLine { x: notchShape.width; y: Math.max(0, notchShape.height - 10) }
                PathLine { x: notchShape.width; y: 0 }
            }
        }

        HoverHandler {
            id: shellHoverHandler
            onHoveredChanged: {
                Fsm.setIslandHovered(hovered)
            }
        }

        // 2. Cabecera integrada (26 px, siempre visible a y=0..26)
        IslandBar {
            id: integratedHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 26
            activeTab: islandWindow.activeTab
            onTabSelected: (key) => islandWindow.activeTab = key
            dashboardOpen: islandWindow.dashboardVisible
            onClicked: islandWindow.toggleDashboard()
        }

        // 3. Contenedor de contenido extendido (fade-in cuando el alto supera los 40 px)
        Item {
            id: bodyContent
            anchors.top: parent.top
            anchors.topMargin: 26
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            clip: true

            opacity: (shell.height > 40) ? 1.0 : 0.0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
            }

            Loader {
                id: stateCardLoader
                anchors.fill: parent
                visible: active
                active: islandWindow.activeCardSource !== ""
                source: islandWindow.activeCardSource
                onLoaded: {
                    if (item && (islandWindow.stateName === "EXPANDED_PERMISSION" || islandWindow.stateName === "EXPANDED_QUESTION")) {
                        item.forceActiveFocus()
                    }
                }
            }

            // HUD unificado cargado bajo demanda según pestaña activa
            Loader {
                id: hudTabLoader
                anchors.fill: parent
                visible: active
                active: islandWindow.hudActive && islandWindow.activeHudTabSource !== ""
                source: islandWindow.activeHudTabSource
            }
        }
    }
}
