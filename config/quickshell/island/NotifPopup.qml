import QtQuick
import Quickshell
import ".."

Item {
    id: notifPopupRoot
    anchors.fill: parent

    readonly property var currentNotif: Notifs.activePopup
    readonly property int queueCount: Notifs.popupQueue.length

    visible: currentNotif !== null
    opacity: visible ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Notifs.pausePopupTimer()
        onExited: Notifs.resumePopupTimer()
        onClicked: Notifs.activateActivePopup()
    }

    Row {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 10

        // Icono / Eye lateral
        Item {
            width: 32
            height: parent.height
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                font.family: Theme.font
                font.pixelSize: 20
                color: notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.urgency === 2 ? Theme.amber : Theme.accent
                text: "\uf06e" // Ojo táctico
            }
        }

        // Separador vertical sutil
        Rectangle {
            width: 1
            height: parent.height - 4
            color: Theme.separator
            anchors.verticalCenter: parent.verticalCenter
        }

        // Contenido textual y botones
        Column {
            width: parent.width - 44
            height: parent.height
            spacing: 2
            anchors.verticalCenter: parent.verticalCenter

            // Cabecera: App + tiempo relativo
            Row {
                width: parent.width
                spacing: 6

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.urgency === 2 ? Theme.amber : Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: notifPopupRoot.currentNotif ? notifPopupRoot.currentNotif.appName.toUpperCase() : ""
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.text
                    elide: Text.ElideRight
                    width: parent.width - 80
                }

                Text {
                    text: notifPopupRoot.queueCount > 0 ? ("+" + notifPopupRoot.queueCount) : ""
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.amber
                }
            }

            // Título
            Text {
                width: parent.width
                text: notifPopupRoot.currentNotif ? notifPopupRoot.currentNotif.summary : ""
                font.family: Theme.font
                font.pixelSize: 11
                font.bold: true
                color: Theme.text
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            // Cuerpo
            Text {
                width: parent.width
                text: notifPopupRoot.currentNotif ? notifPopupRoot.currentNotif.body : ""
                font.family: Theme.font
                font.pixelSize: 10
                color: Theme.muted
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            // Fila de acciones tácticas
            Row {
                spacing: 6
                anchors.right: parent.right

                // Acciones interactivas de la notificación si la app las proporciona
                Repeater {
                    model: {
                        if (!notifPopupRoot.currentNotif || !notifPopupRoot.currentNotif.ref) return []
                        let acts = notifPopupRoot.currentNotif.ref.actions
                        if (!acts) return []
                        let list = []
                        for (let i = 0; i < acts.length; i++) {
                            let a = acts[i]
                            if (a && a.identifier !== "default") {
                                list.push(a)
                            }
                        }
                        return list
                    }

                    Rectangle {
                        required property var modelData
                        height: 18
                        width: actTxt.implicitWidth + 14
                        radius: 3
                        color: actM.containsMouse ? Theme.accent : "#0d1f0f"
                        border.color: Theme.accent
                        border.width: 1

                        Text {
                            id: actTxt
                            anchors.centerIn: parent
                            text: modelData.text || modelData.identifier || "Opción"
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: true
                            color: actM.containsMouse ? Theme.bg : Theme.accent
                        }

                        MouseArea {
                            id: actM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                try {
                                    modelData.invoke()
                                } catch(e) {
                                    Notifs.invokeNotificationAction(modelData.identifier || modelData.id)
                                }
                                let app = (notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.appName) || ""
                                Notifs.focusApp(app)
                                Notifs.nextPopup()
                            }
                        }
                    }
                }

                // Campo de respuesta interactiva inline si la notificación lo soporta
                Rectangle {
                    visible: !!(notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.ref && notifPopupRoot.currentNotif.ref.hasInlineReply)
                    height: 18
                    width: Math.min(180, parent.width - 90)
                    radius: 3
                    color: "#081109"
                    border.color: replyField.activeFocus ? Theme.accent : Theme.separator
                    border.width: 1

                    TextInput {
                        id: replyField
                        anchors.fill: parent
                        anchors.margins: 2
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.text
                        clip: true

                        Text {
                            anchors.fill: parent
                            text: (notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.ref && notifPopupRoot.currentNotif.ref.inlineReplyPlaceholder) || "Responder... [⏎]"
                            font.family: Theme.font
                            font.pixelSize: 8
                            color: Theme.muted
                            visible: !replyField.text && !replyField.activeFocus
                        }

                        onAccepted: {
                            if (text.trim().length > 0 && notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.ref) {
                                try {
                                    notifPopupRoot.currentNotif.ref.sendInlineReply(text.trim())
                                } catch(e) {}
                                text = ""
                                let app = (notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.appName) || ""
                                Notifs.focusApp(app)
                                Notifs.nextPopup()
                            }
                        }
                    }
                }

                // Botón Descartar
                Rectangle {
                    width: 72
                    height: 18
                    radius: 3
                    color: dismissHover.containsMouse ? Theme.separator : "transparent"
                    border.width: 1
                    border.color: dismissHover.containsMouse ? Theme.danger : Theme.separator

                    Text {
                        anchors.centerIn: parent
                        text: "DESCARTAR"
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: true
                        color: dismissHover.containsMouse ? Theme.danger : Theme.muted
                    }

                    MouseArea {
                        id: dismissHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifs.dismissActivePopup()
                    }
                }
            }
        }
    }
}
