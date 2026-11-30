import QtQuick
import Quickshell
import ".."

Item {
    id: diffPreviewRoot
    anchors.fill: parent

    readonly property var req: AgentBridge.currentRequest
    readonly property string diffRaw: (req && req.syntheticDiff) ? req.syntheticDiff : ((AgentBridge.lastEvent && AgentBridge.lastEvent.payload && AgentBridge.lastEvent.payload.diff) ? AgentBridge.lastEvent.payload.diff : "")
    readonly property var diffLines: diffRaw ? diffRaw.split("\n") : []

    onVisibleChanged: {
        if (visible) diffPreviewRoot.forceActiveFocus()
    }

    focus: true
    Keys.onEscapePressed: Fsm.showDiffPreview = false
    Keys.onSpacePressed: Fsm.showDiffPreview = false

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 6

        // Header
        Item {
            width: parent.width
            height: 20

            Row {
                anchors.left: parent.left
                anchors.right: diffStatsRow.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Rectangle {
                    width: 7; height: 7; radius: 4
                    color: Theme.amber
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: diffPreviewRoot.req ? diffPreviewRoot.req.projectName : "POM-2 Project"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.text
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "· " + (diffPreviewRoot.req ? diffPreviewRoot.req.toolName : "Edit") + " · " + (diffPreviewRoot.req ? diffPreviewRoot.req.filePath : "diff preview")
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.muted
                    elide: Text.ElideMiddle
                    width: parent.width - 140
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                id: diffStatsRow
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    text: "+" + (diffPreviewRoot.req ? diffPreviewRoot.req.diffAdditions : 0)
                    font.family: Theme.font
                    font.pixelSize: 9
                    font.bold: true
                    color: Theme.accent
                }

                Text {
                    text: "-" + (diffPreviewRoot.req ? diffPreviewRoot.req.diffDeletions : 0)
                    font.family: Theme.font
                    font.pixelSize: 9
                    font.bold: true
                    color: Theme.danger
                }

                Rectangle {
                    width: 54
                    height: 18
                    radius: 0
                    color: closeDiffM.containsMouse ? "#112213" : "#081109"
                    border.color: Theme.separator
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "▲ HIDE"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        font.bold: true
                        color: Theme.accent
                    }

                    MouseArea {
                        id: closeDiffM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Fsm.showDiffPreview = false
                    }
                }
            }
        }

        // Visor de Código con Scroll (§10.1)
        Rectangle {
            width: parent.width
            height: parent.height - 56
            radius: 0
            color: "#0a140b"
            border.color: Theme.separator
            border.width: 1
            clip: true

            Flickable {
                id: flick
                anchors.fill: parent
                anchors.margins: 4
                contentWidth: width
                contentHeight: codeCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Column {
                    id: codeCol
                    width: flick.width
                    spacing: 1

                    Repeater {
                        model: diffPreviewRoot.diffLines

                        Rectangle {
                            required property var modelData
                            required property int index
                            width: codeCol.width
                            height: 18
                            radius: 0

                            readonly property bool isAdd: modelData.startsWith("+") && !modelData.startsWith("+++")
                            readonly property bool isDel: modelData.startsWith("-") && !modelData.startsWith("---")
                            readonly property bool isHunk: modelData.startsWith("@@")

                            color: isAdd ? "#142618" : (isDel ? "#261414" : (isHunk ? "#101e12" : "transparent"))

                            // Barra vertical indicadora izquierda de 2px (§10.1)
                            Rectangle {
                                width: 2
                                height: parent.height
                                anchors.left: parent.left
                                color: isAdd ? Theme.accent : (isDel ? Theme.danger : (isHunk ? Theme.amber : "transparent"))
                                visible: isAdd || isDel || isHunk
                            }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 4
                                spacing: 6

                                // Número de línea (columna fija 28px §10.1)
                                Text {
                                    width: 28
                                    horizontalAlignment: Text.AlignRight
                                    text: String(index + 1)
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSm
                                    color: Theme.muted
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: modelData
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSm
                                    font.bold: isAdd || isDel || isHunk
                                    color: isAdd ? Theme.accent : (isDel ? Theme.danger : (isHunk ? Theme.amber : Theme.text))
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    width: parent.width - 40
                                }
                            }
                        }
                    }
                }
            }
        }

        // Fila de acciones (§9.2)
        Row {
            width: parent.width
            height: 24
            spacing: 8
            layoutDirection: Qt.RightToLeft

            // Botón Cerrar (modo inspección sin permiso pendiente)
            Rectangle {
                visible: !diffPreviewRoot.req
                width: 96
                height: parent.height
                radius: 0
                color: dCloseM.containsMouse ? Theme.surfaceSubtle : Theme.surface
                border.color: Theme.accent
                border.width: 1

                Text { anchors.centerIn: parent; text: "Cerrar (Esc)"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.accent }
                MouseArea {
                    id: dCloseM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Fsm.showDiffPreview = false
                }
            }

            // Deny
            Rectangle {
                visible: !!diffPreviewRoot.req
                width: 76
                height: parent.height
                radius: 0
                color: dDenyM.containsMouse ? "#1c1111" : Theme.surface
                border.color: dDenyM.containsMouse ? Theme.danger : Theme.separator
                border.width: 1

                Text { anchors.centerIn: parent; text: "Deny (Esc)"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.danger }
                MouseArea {
                    id: dDenyM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Fsm.showDiffPreview = false
                        if (diffPreviewRoot.req) AgentBridge.deny(diffPreviewRoot.req.requestId)
                    }
                }
            }

            // Terminal
            Rectangle {
                visible: !!diffPreviewRoot.req
                width: 86
                height: parent.height
                radius: 0
                color: dTermM.containsMouse ? "#1c1f13" : Theme.surface
                border.color: Theme.separator
                border.width: 1

                Text { anchors.centerIn: parent; text: "Terminal (T)"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.amber }
                MouseArea {
                    id: dTermM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Fsm.showDiffPreview = false
                        if (diffPreviewRoot.req) AgentBridge.terminal(diffPreviewRoot.req.requestId)
                    }
                }
            }

            // Allow
            Rectangle {
                visible: !!diffPreviewRoot.req
                width: 86
                height: parent.height
                radius: 0
                color: dAllowM.containsMouse ? Theme.accent : Theme.border
                border.color: Theme.accent
                border.width: 1

                Text { anchors.centerIn: parent; text: "Allow (⏎)"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; font.bold: true; color: Theme.bg }
                MouseArea {
                    id: dAllowM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Fsm.showDiffPreview = false
                        if (diffPreviewRoot.req) AgentBridge.allow(diffPreviewRoot.req.requestId)
                    }
                }
            }

            // Always
            Rectangle {
                visible: !!diffPreviewRoot.req
                width: 80
                height: parent.height
                radius: 0
                color: dAlwaysM.containsMouse ? "#142416" : Theme.surface
                border.color: Theme.separator
                border.width: 1

                Text { anchors.centerIn: parent; text: "Always"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.text }
                MouseArea {
                    id: dAlwaysM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Fsm.showDiffPreview = false
                        if (diffPreviewRoot.req) AgentBridge.always(diffPreviewRoot.req.requestId)
                    }
                }
            }
        }
    }
}

