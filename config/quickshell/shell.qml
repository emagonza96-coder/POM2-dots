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

            NotifIndicator {
                onClicked: hangingIsland.toggleDashboard()
            }
            Volume {}
            Battery {}
            Network {}
        }

        // Bahía central táctica POM-2 que aprovecha todo el espacio disponible en la barra
        Item {
            id: centralBay
            anchors.left: barLeft.right
            anchors.right: barRight.left
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.top: parent.top
            anchors.bottom: parent.bottom

            IslandBar {
                id: centralIsland
                anchors.fill: parent
                dashboardOpen: hangingIsland.dashboardVisible
                onClicked: hangingIsland.toggleDashboard()
            }
        }

        // Borde inferior continuo de la barra en reposo
        Rectangle {
            id: idleBarBorder
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.separator
            visible: hangingIsland.notchHeight === 0
        }

        // Contorno táctico de la barra fusionado con el notch cuando desciende la Isla
        Item {
            id: waybarContour
            anchors.fill: parent
            opacity: (hangingIsland.notchHeight > 0 && hangingIsland.currentShellWidth > 0) ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

            // Ala izquierda de la barra (unida directamente al notch central)
            Rectangle {
                id: barBorderLeft
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                width: Math.max(0, Math.round((root.width - hangingIsland.currentShellWidth) / 2) + 1)
                height: 1
                color: Theme.border
            }

            // Ala derecha de la barra (unida directamente al notch central)
            Rectangle {
                id: barBorderRight
                anchors.left: parent.left
                anchors.leftMargin: Math.round((root.width + hangingIsland.currentShellWidth) / 2) - 1
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.border
            }
        }
    }

    // Isla colgante HUD (layer-shell PanelWindow con máscara y resorte)
    Island {
        id: hangingIsland
    }
}
