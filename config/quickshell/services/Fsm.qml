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
}
