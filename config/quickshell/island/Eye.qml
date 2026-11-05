import QtQuick
import Quickshell
import ".."

Item {
    id: eyeRoot
    width: 22
    height: 22
    implicitWidth: 22
    implicitHeight: 22

    // Estado del ojo: "idle" | "active" | "alert" | "error" | "dnd" (§9.1)
    property string stateName: {
        if (Notifs.dnd) return "dnd"
        if (AgentBridge.currentRequest !== null) return "alert"
        if (Notifs.activePopup !== null && Notifs.activePopup.urgency === 2) return "alert" // Critical
        if (AgentBridge.isAgentWorking) return "active"
        if (Notifs.unreadCount > 0) return "active"
        return "idle"
    }

    readonly property string glyph: stateName === "dnd" ? "\uf070" : "\uf06e"

    readonly property color eyeColor: {
        switch (stateName) {
            case "active": return Theme.accent
            case "alert":  return Theme.amber
            case "error":  return Theme.danger
            case "dnd":    return Theme.muted
            default:       return Theme.muted
        }
    }

    Text {
        id: eyeGlyph
        anchors.centerIn: parent
        text: eyeRoot.glyph
        font.family: Theme.font
        font.pixelSize: 15
        color: eyeRoot.eyeColor
        Behavior on color { ColorAnimation { duration: 200 } }
    }

    // Pulso solo en alerta (según §9.1)
    SequentialAnimation {
        running: eyeRoot.stateName === "alert"
        loops: Animation.Infinite
        NumberAnimation { target: eyeGlyph; property: "scale"; to: 1.25; duration: 400; easing.type: Easing.InOutQuad }
        NumberAnimation { target: eyeGlyph; property: "scale"; to: 1.0; duration: 400; easing.type: Easing.InOutQuad }
    }
}
