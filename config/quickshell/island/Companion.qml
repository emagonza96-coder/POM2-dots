import QtQuick
import Quickshell
import ".."

Item {
    id: companionRoot
    width: 44
    height: 44
    implicitWidth: 44
    implicitHeight: 44

    property string stateName: {
        if (Notifs.dnd) return "dnd"
        if (AgentBridge.currentRequest !== null) return "alert"
        if (Notifs.activePopup !== null && Notifs.activePopup.urgency === 2) return "alert"
        if (AgentBridge.isAgentWorking) return "active"
        if (Notifs.unreadCount > 0) return "active"
        return "idle"
    }

    readonly property color eyeColor: {
        switch (stateName) {
            case "active": return Theme.accent
            case "alert":  return Theme.amber
            case "error":  return Theme.danger
            case "dnd":    return Theme.muted
            default:       return Theme.muted
        }
    }

    property real jumpSquash: 0.0
    property real breathScale: 1.0
    property real pupilX: 0.0
    property real pupilY: 0.0
    property real animTime: 0.0

    // Animación de respiración y física cuando está activo (solo si el notch está expandido > 26px)
    Timer {
        id: animTimer
        interval: 16
        running: companionRoot.visible && (typeof islandWindow !== "undefined" ? islandWindow.notchHeight > 26 : true) && (companionRoot.stateName !== "idle" || companionRoot.jumpSquash > 0.01)
        repeat: true
        onTriggered: {
            companionRoot.animTime += 16
            let breath = Math.sin(companionRoot.animTime * 0.0035) * 0.04
            let sy = 1.0 + breath + companionRoot.jumpSquash
            let sx = 1.0 / Math.sqrt(Math.max(0.5, sy))
            compScale.xScale = sx
            compScale.yScale = sy
            canvas.requestPaint()
        }
    }

    // Impulso de salto al terminar tarea (§7.4 / §6.5)
    Connections {
        target: AgentBridge
        function onLastStoppedSessionChanged() {
            if (AgentBridge.lastStoppedSession !== null) {
                jumpAnim.restart()
            }
        }
    }

    SequentialAnimation {
        id: jumpAnim
        NumberAnimation { target: companionRoot; property: "jumpSquash"; to: 0.35; duration: 140; easing.type: Easing.OutQuad }
        NumberAnimation { target: companionRoot; property: "jumpSquash"; to: -0.15; duration: 160; easing.type: Easing.InOutQuad }
        NumberAnimation { target: companionRoot; property: "jumpSquash"; to: 0.0; duration: 120; easing.type: Easing.OutBounce }
    }

    Item {
        id: scaler
        anchors.centerIn: parent
        width: parent.width
        height: parent.height

        transform: Scale {
            id: compScale
            origin.x: scaler.width / 2
            origin.y: scaler.height / 2
            xScale: 1.0
            yScale: 1.0
        }

        Canvas {
            id: canvas
            anchors.fill: parent

            onPaint: {
                let ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                let cx = width / 2
                let cy = height / 2
                let radius = Math.min(cx, cy) - 4

                // Anillo exterior esférico
                ctx.beginPath()
                ctx.arc(cx, cy, radius, 0, 2 * Math.PI)
                ctx.strokeStyle = companionRoot.eyeColor
                ctx.lineWidth = 1.5
                ctx.stroke()

                // Círculo interior / iris
                ctx.beginPath()
                ctx.arc(cx, cy, radius * 0.55, 0, 2 * Math.PI)
                ctx.fillStyle = companionRoot.stateName === "alert" ? "#22190c" : "#0d1f11"
                ctx.fill()
                ctx.strokeStyle = companionRoot.eyeColor
                ctx.lineWidth = 1
                ctx.stroke()

                // Pupila con desplazamiento esférico 3D (§7.4)
                let px = cx + companionRoot.pupilX
                let py = cy + companionRoot.pupilY
                let pRad = radius * (companionRoot.stateName === "alert" ? 0.32 : 0.22)

                ctx.beginPath()
                ctx.arc(px, py, pRad, 0, 2 * Math.PI)
                ctx.fillStyle = companionRoot.eyeColor
                ctx.fill()

                // Glint / brillo táctico
                ctx.beginPath()
                ctx.arc(px - pRad * 0.3, py - pRad * 0.3, pRad * 0.35, 0, 2 * Math.PI)
                ctx.fillStyle = "#ffffff"
                ctx.fill()
            }
        }
    }
}

