import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
import ".."
import "tabs"

PanelWindow {
    id: islandWindow
    implicitWidth: 600
    implicitHeight: 480
    anchors.top: true
    margins.top: 26 // Altura de la barra (26px)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top

    WlrLayershell.keyboardFocus: (dashboardVisible || islandWindow.stateName === "EXPANDED_QUESTION" || islandWindow.stateName === "NOTIF_POPUP" || islandWindow.stateName === "EXPANDED_CHAT" || islandWindow.stateName === "EXPANDED_DROP" || islandWindow.stateName === "EXPANDED_DIFF_PREVIEW" || islandWindow.stateName === "EXPANDED_IDE_VIEW" || islandWindow.stateName === "COMPACT_CODE_TICKER") ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property alias notchHeight: shell.height
    readonly property alias currentShellWidth: shell.width

    property bool dashboardVisible: false
    property string activeTab: "dash"

    property string stateName: Fsm.getActiveState(dashboardVisible)

    function toggleDashboard() {
        dashboardVisible = !dashboardVisible
    }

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

    Rectangle {
        id: shell
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        visible: shell.height > 0

        focus: islandWindow.dashboardVisible
        Keys.onEscapePressed: islandWindow.dashboardVisible = false

        width: States.widthFor(islandWindow.stateName)
        height: States.heightFor(islandWindow.stateName)

        Behavior on width {
            SpringAnimation { spring: 3; damping: 0.25; epsilon: 0.25 }
        }
        Behavior on height {
            SpringAnimation { spring: 3; damping: 0.25; epsilon: 0.25 }
        }

        color: Theme.surface
        border.width: 0

        readonly property color borderColor: States.borderFor(islandWindow.stateName)

        // Contorno táctico completo (el techo ahora es visible — la isla nace desde arriba de la barra)
        Rectangle { width: 1; color: shell.borderColor; anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom }
        Rectangle { width: 1; color: shell.borderColor; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom }
        Rectangle { height: 1; color: shell.borderColor; anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right }
        Rectangle { height: 1; color: shell.borderColor; anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right }

        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: 8
        bottomRightRadius: 8
        clip: true

        HoverHandler {
            id: shellHoverHandler
            onHoveredChanged: {
                Fsm.setIslandHovered(hovered)
            }
        }

        NotifPopup {
            anchors.fill: parent
            visible: islandWindow.stateName === "NOTIF_POPUP"
        }

        PermissionCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "EXPANDED_PERMISSION"
        }

        DiffPreviewCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "EXPANDED_DIFF_PREVIEW"
        }

        QuestionCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "EXPANDED_QUESTION"
        }

        DropCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "EXPANDED_DROP"
        }

        ChatCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "EXPANDED_CHAT"
        }

        CodeTickerCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "COMPACT_CODE_TICKER"
        }

        IdeInspectorCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "EXPANDED_IDE_VIEW"
        }

        ActivitySplit {
            anchors.fill: parent
            visible: islandWindow.stateName === "EXPANDED_SPLIT" || islandWindow.stateName === "EXPANDED_SPLIT_ACTIVITY"
        }

        SummaryCard {
            anchors.fill: parent
            visible: islandWindow.stateName === "SUMMARY_STOP"
        }

        // Pestañas integradas directamente en el notch
        Item {
            id: dashboardView
            anchors.fill: parent
            visible: islandWindow.stateName === "DASHBOARD"

            // Cabecera de pestañas
            Item {
                id: tabsHeader
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 26

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: Theme.separator
                }

                Row {
                    anchors.fill: parent
                    spacing: 0

                    Repeater {
                        model: [
                            { key: "dash",   label: "01 // DASH" },
                            { key: "perf",   label: "02 // PERF" },
                            { key: "media",  label: "03 // MEDIA" },
                            { key: "notifs", label: "04 // NOTIF" },
                            { key: "agent",  label: "05 // AGENT" }
                        ]

                        Item {
                            required property var modelData
                            width: tabsHeader.width / 5
                            height: tabsHeader.height
                            property bool isActive: islandWindow.activeTab === modelData.key
                            property bool isHovered: tMouse.containsMouse

                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                height: 2
                                width: isActive ? parent.width * 0.75 : 0
                                radius: 0
                                color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: isActive
                                color: isActive ? Theme.accent : (isHovered ? Theme.text : Theme.muted)
                            }

                            MouseArea {
                                id: tMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: islandWindow.activeTab = modelData.key
                            }
                        }
                    }
                }
            }

            // Vistas modulares
            Item {
                id: tabsContentArea
                anchors.top: tabsHeader.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 10
                anchors.topMargin: 8

                DashTab {
                    anchors.fill: parent
                    visible: islandWindow.activeTab === "dash"
                }

                PerfTab {
                    anchors.fill: parent
                    visible: islandWindow.activeTab === "perf"
                }

                MediaTab {
                    anchors.fill: parent
                    visible: islandWindow.activeTab === "media"
                }

                NotifsTab {
                    anchors.fill: parent
                    visible: islandWindow.activeTab === "notifs"
                }

                AgentTab {
                    anchors.fill: parent
                    visible: islandWindow.activeTab === "agent"
                }
            }
        }
    }
}
