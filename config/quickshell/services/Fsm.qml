pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import ".."

Item {
    id: fsmRoot

    property bool barHovered: false
    property bool islandHovered: false
    property bool isHovered: false

    property bool showDiffPreview: false
    property bool chatOpen: false
    property bool ideViewExpanded: false

    // Timer de apertura por hover sobre la barra (150ms)
    Timer {
        id: hoverOpenTimer
        interval: 150
        repeat: false
        onTriggered: {
            if (fsmRoot.barHovered) {
                fsmRoot.isHovered = true
            }
        }
    }

    // Timer de cierre suave (grace period de 280ms para evitar cierres bruscos sin quedarse atascado)
    Timer {
        id: hoverCloseTimer
        interval: 280
        repeat: false
        onTriggered: {
            if (!fsmRoot.barHovered && !fsmRoot.islandHovered) {
                fsmRoot.isHovered = false
            }
        }
    }

    function setBarHovered(h) {
        barHovered = h
        if (h) {
            hoverCloseTimer.stop()
            if (!isHovered && !hoverOpenTimer.running) {
                hoverOpenTimer.restart()
            }
        } else {
            hoverOpenTimer.stop()
            checkCollapse()
        }
    }

    function setIslandHovered(h) {
        islandHovered = h
        if (h) {
            hoverCloseTimer.stop()
        } else {
            checkCollapse()
        }
    }

    function checkCollapse() {
        if (!barHovered && !islandHovered && isHovered) {
            hoverCloseTimer.restart()
        }
    }

    function cancelHover() {
        hoverOpenTimer.stop()
        hoverCloseTimer.stop()
        barHovered = false
        islandHovered = false
        isHovered = false
    }

    function getActiveState(dashboardRequested) {
        // 1. Cuestionario interactivo AskUserQuestion (§7.1: Prioridad 900)
        if (AgentBridge.currentQuestion !== null) {
            return "EXPANDED_QUESTION"
        }

        // 2. Previsualización de Diff sintético expandido (§10.1)
        if (fsmRoot.showDiffPreview) {
            return "EXPANDED_DIFF_PREVIEW"
        }

        // 3. Permiso pendiente de agente (§7.1: Prioridad 900)
        if (AgentBridge.currentRequest !== null) {
            return "EXPANDED_PERMISSION"
        }

        // 4. Notificación crítica del sistema (§7.1: Prioridad 800)
        if (Notifs.activePopup !== null && Notifs.activePopup.urgency === NotificationUrgency.Critical) {
            return "NOTIF_POPUP"
        }

        // 5. Inspector IDE en vivo expandido por demanda (§13.2)
        if (fsmRoot.ideViewExpanded) {
            return "EXPANDED_IDE_VIEW"
        }

        // 6. Notificación normal (§7.1: Prioridad 400)
        if (Notifs.activePopup !== null) {
            return "NOTIF_POPUP"
        }

        // 7. HUD unificado (Fusión de Hover y Super+D / Dashboard)
        if (dashboardRequested || fsmRoot.isHovered) {
            return "EXPANDED_HUD"
        }

        // 8. Drag & Drop Context Ingest (§10.3)
        if (AgentBridge.droppedFile !== null) {
            return "EXPANDED_DROP"
        }

        // 9. Chat integrado en streaming (§11)
        if (fsmRoot.chatOpen || AgentBridge.isChatStreaming) {
            return "EXPANDED_CHAT"
        }

        // 10. Resumen de agente recién terminado (§6.5 & §9.1: Prioridad 100)
        if (AgentBridge.lastStoppedSession !== null) {
            return "SUMMARY_STOP"
        }

        // 11. Reposo: La isla permanece enrasada en cabecera compacta (26 px).
        return "COMPACT"
    }
}
