import Quickshell
import Quickshell.Wayland
import QtQuick
import "modules/bar"
import "island"
import "modules/popups"
import "bar"
import "."

Scope {
    // Forzar inicialización temprana de singletons con sockets y estados
    readonly property var _bridge: AgentBridge
    readonly property var _fsm: Fsm

    PanelWindow {
        id: root
        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 26
        color: Theme.surface

        Row {
            id: barLeft
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 18
            spacing: 12

            Clock {}

            Text {
                text: "//"
                font.family: Theme.font
                font.pixelSize: 10
                font.bold: true
                color: Theme.separator
                anchors.verticalCenter: parent.verticalCenter
            }

            Workspace {}
        }

        Row {
            id: barRight
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 18
            spacing: 12

            Volume {}
            Battery {}
            Network {}
        }

        // Borde inferior táctico de la barra (1 px) interrumpido bajo el notch
        Rectangle {
            id: barBorderLeft
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.separator
            width: Math.max(0, Math.round((root.width - hangingIsland.currentShellWidth) / 2))
        }

        Rectangle {
            id: barBorderRight
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.separator
            width: Math.max(0, Math.round((root.width - hangingIsland.currentShellWidth) / 2))
        }
    }

    // Notch táctico biselado POM-2 (fusión total a y=0 en layer Overlay)
    Island {
        id: hangingIsland
    }
}
