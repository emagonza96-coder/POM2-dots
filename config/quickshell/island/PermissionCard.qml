import QtQuick
import Quickshell
import ".."
import "../components"

Item {
    id: permRoot
    anchors.fill: parent

    readonly property var req: AgentBridge.currentRequest
    readonly property bool isHighRisk: req && req.risk ? req.risk.isHighRisk : false
    readonly property bool isDestructive: req && req.risk ? (req.risk.isDestructive || req.risk.level === "Destructive" || req.risk.isHighRisk) : false
    property bool allowArmed: false

    Timer {
        id: antiReflexTimer
        interval: 350
        running: permRoot.visible
        repeat: false
        onTriggered: permRoot.allowArmed = true
    }

    onVisibleChanged: {
        if (visible) {
            permRoot.allowArmed = false
            antiReflexTimer.restart()
            permRoot.forceActiveFocus()
        }
    }

    onReqChanged: {
        permRoot.allowArmed = false
        antiReflexTimer.restart()
    }

    focus: true
    Keys.onEscapePressed: {
        if (permRoot.req) AgentBridge.deny(permRoot.req.requestId)
    }
    Keys.onReturnPressed: (event) => {
        if (event.modifiers & Qt.ControlModifier) {
            if (!permRoot.isDestructive && permRoot.allowArmed && permRoot.req) {
                AgentBridge.always(permRoot.req.requestId)
            }
        } else if (permRoot.allowArmed) {
            if (permRoot.req) AgentBridge.allow(permRoot.req.requestId)
        }
    }
    Keys.onSpacePressed: {
        if (permRoot.req && (permRoot.req.syntheticDiff || permRoot.req.filePath)) {
            Fsm.showDiffPreview = !Fsm.showDiffPreview
        }
    }
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_T) {
            if (permRoot.req) AgentBridge.terminal(permRoot.req.requestId)
        }
    }

    Row {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 10

        // Columna izquierda: Compañero en alerta táctica
        Rectangle {
            width: 50
            height: parent.height
            color: Theme.surfaceSubtle
            border.color: permRoot.isHighRisk ? Theme.danger : Theme.separator
            border.width: 1
            radius: 0

            Companion {
                anchors.centerIn: parent
                width: 42
                height: 42
            }
        }

        // Columna derecha: Detalles de la solicitud y botones de decisión
        Item {
            width: parent.width - 60
            height: parent.height

            Column {
                id: pHeaderCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 4

                SessionTabs {
                    width: parent.width
                    visible: AgentBridge.pendingRequests.length > 1
                }

                // Fila 1: Proyecto, estado, badge de agente, alerta HIGH RISK
                Row {
                    id: pHeaderRow
                    width: parent.width
                    spacing: 6

                    Rectangle {
                        width: 7
                        height: 7
                        radius: 0
                        color: permRoot.isHighRisk ? Theme.danger : Theme.amber
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: permRoot.req ? permRoot.req.projectName : "POM-2 Project"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                        color: Theme.text
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "needs permission"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Insignia de ALTO RIESGO
                    Rectangle {
                        visible: permRoot.isHighRisk
                        height: 16
                        width: riskTxt.implicitWidth + 8
                        radius: 0
                        color: "#2b1010"
                        border.color: Theme.danger
                        border.width: 1
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            id: riskTxt
                            anchors.centerIn: parent
                            text: "[ ! HIGH RISK ]"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: Theme.danger
                        }

                        SequentialAnimation on opacity {
                            running: permRoot.isHighRisk
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.4; duration: 400; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 1.0; duration: 400; easing.type: Easing.InOutQuad }
                        }
                    }

                    Item { width: 4; height: 1 }

                    // Badge de agente
                    Rectangle {
                        height: 16
                        width: agentTagText.implicitWidth + 8
                        color: "#142416"
                        border.color: Theme.separator
                        border.width: 1
                        radius: 0
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            id: agentTagText
                            anchors.centerIn: parent
                            text: "[" + (permRoot.req ? permRoot.req.agentId : "agent") + "]"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            color: Theme.accent
                        }
                    }
                }

                // Fila 2: Herramienta y botón DIFF
                Row {
                    id: pToolRow
                    width: parent.width
                    spacing: 6

                    Text {
                        text: (permRoot.req && (permRoot.req.toolName === "read_file" || permRoot.req.toolName === "view_file")) ? "📄" : ((permRoot.req && (permRoot.req.toolName === "edit_file" || permRoot.req.toolName === "write_file")) ? "✎" : "󰞷")
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        color: permRoot.isHighRisk ? Theme.danger : Theme.amber
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: (permRoot.req ? permRoot.req.toolName : "Bash") + " ·"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.text
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        width: parent.width - (diffBtn.visible ? 130 : 70)
                        text: permRoot.req ? (permRoot.req.commandSummary || (permRoot.isDestructive ? "Acción destructiva detectada" : "Confirmación requerida")) : ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        id: diffBtn
                        visible: !!(permRoot.req && (permRoot.req.syntheticDiff || permRoot.req.filePath))
                        width: 52
                        height: 16
                        radius: 0
                        color: diffMouse.containsMouse ? "#112213" : "#0a140b"
                        border.color: diffMouse.containsMouse ? Theme.accent : Theme.separator
                        border.width: 1
                        anchors.verticalCenter: parent.verticalCenter

                        Row {
                            anchors.centerIn: parent
                            spacing: 3
                            Text { text: "DIFF"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; font.bold: true; color: Theme.accent }
                            Text { text: "▾"; font.pixelSize: Theme.fontSizeSm; color: Theme.accent }
                        }

                        MouseArea {
                            id: diffMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Fsm.showDiffPreview = !Fsm.showDiffPreview
                        }
                    }
                }
            }

            // Recuadro táctico de comando / detalles multilínea
            Rectangle {
                id: pCmdBox
                anchors.top: pHeaderCol.bottom
                anchors.topMargin: 4
                anchors.bottom: pButtonsRow.top
                anchors.bottomMargin: 6
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 4
                color: "#050b06"
                border.color: permRoot.isHighRisk ? Theme.danger : Theme.separator
                border.width: 1
                radius: 0
                clip: true

                Flickable {
                    id: cmdFlick
                    anchors.fill: parent
                    anchors.margins: 4
                    contentWidth: width
                    contentHeight: cmdCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: cmdCol
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: {
                                if (!permRoot.req) return ["Sin comando"]
                                if (permRoot.req.risk && permRoot.req.risk.lines && permRoot.req.risk.lines.length > 0) {
                                    return permRoot.req.risk.lines
                                }
                                let raw = permRoot.req.command || permRoot.req.filePath || "Operación pendiente"
                                return [raw]
                            }

                            Row {
                                width: cmdCol.width
                                spacing: 4

                                Text {
                                    text: (permRoot.req && permRoot.req.toolName && (permRoot.req.toolName.includes("file") || permRoot.req.toolName.includes("read"))) ? "→" : "$"
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSm
                                    font.bold: true
                                    color: permRoot.isHighRisk ? Theme.danger : Theme.muted
                                    width: 10
                                }

                                Text {
                                    width: parent.width - 14
                                    text: modelData
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSm
                                    color: permRoot.isHighRisk ? Theme.danger : Theme.text
                                    wrapMode: Text.Wrap
                                }
                            }
                        }
                    }
                }
            }

            // Fila 3: Matriz de 4 Botones: Deny / Terminal / Allow / Always
            Row {
                id: pButtonsRow
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 12
                height: 22
                spacing: 5

                // DENY (Esc)
                Rectangle {
                    width: (!permRoot.isDestructive) ? 68 : 84
                    height: 22
                    radius: 0
                    color: denyMouse.containsMouse ? "#1c1111" : Theme.surface
                    border.color: denyMouse.containsMouse ? Theme.danger : Theme.separator
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Deny (Esc)"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: denyMouse.containsMouse ? Theme.danger : Theme.text
                    }

                    MouseArea {
                        id: denyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (permRoot.req) AgentBridge.deny(permRoot.req.requestId)
                        }
                    }
                }

                // TERMINAL (T)
                Rectangle {
                    width: (!permRoot.isDestructive) ? 78 : 106
                    height: 22
                    radius: 0
                    color: termMouse.containsMouse ? "#1c1f13" : Theme.surface
                    border.color: termMouse.containsMouse ? Theme.amber : Theme.separator
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Text { text: "󰞷"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: termMouse.containsMouse ? Theme.amber : Theme.muted }
                        Text {
                            text: AgentBridge.currentSurface === "ide" ? "IDE (T)" : "Terminal (T)"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: termMouse.containsMouse ? Theme.amber : Theme.text
                        }
                    }

                    MouseArea {
                        id: termMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (permRoot.req) AgentBridge.terminal(permRoot.req.requestId)
                        }
                    }
                }

                // ALLOW (Enter)
                Rectangle {
                    width: (!permRoot.isDestructive) ? 78 : 106
                    height: 22
                    radius: 0
                    color: (!permRoot.allowArmed) ? "#1a2a1c" : (allowMouse.containsMouse ? Theme.accent : Theme.border)
                    border.color: permRoot.allowArmed ? Theme.accent : Theme.separator
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: permRoot.allowArmed ? "Allow (⏎)" : "Wait..."
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: permRoot.allowArmed ? Theme.bg : Theme.muted
                    }

                    MouseArea {
                        id: allowMouse
                        anchors.fill: parent
                        hoverEnabled: permRoot.allowArmed
                        cursorShape: permRoot.allowArmed ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                        onClicked: {
                            if (permRoot.allowArmed && permRoot.req) {
                                AgentBridge.allow(permRoot.req.requestId)
                            }
                        }
                    }
                }

                // ALWAYS (Ctrl+Enter) - Oculto si risk == destructive
                Rectangle {
                    width: 74
                    height: 22
                    radius: 0
                    visible: !permRoot.isDestructive
                    color: (!permRoot.allowArmed) ? Theme.surface : (alwaysMouse.containsMouse ? "#142416" : Theme.surface)
                    border.color: (!permRoot.allowArmed) ? Theme.separator : (alwaysMouse.containsMouse ? Theme.accent : Theme.separator)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: permRoot.allowArmed ? "Always" : "Wait..."
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: (!permRoot.allowArmed) ? Theme.muted : (alwaysMouse.containsMouse ? Theme.accent : Theme.text)
                    }

                    MouseArea {
                        id: alwaysMouse
                        anchors.fill: parent
                        hoverEnabled: permRoot.allowArmed
                        cursorShape: permRoot.allowArmed ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                        onClicked: {
                            if (permRoot.allowArmed && permRoot.req && !permRoot.isDestructive) {
                                AgentBridge.always(permRoot.req.requestId)
                            }
                        }
                    }
                }
            }
        }
    }
}
