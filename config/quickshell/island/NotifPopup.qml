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
        anchors.margins: 4
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        // Icono / Eye lateral
        Rectangle {
            width: 24
            height: 24
            radius: 0
            color: Theme.surfaceSubtle
            border.color: Theme.separator
            border.width: 1
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.urgency === 2 ? Theme.amber : Theme.accent
                text: "\uf06e"
            }
        }

        // Texto central (App + Summary + Body)
        Column {
            width: parent.width - 24 - 8 - actionsRow.width - 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            clip: true

            Row {
                width: parent.width
                spacing: 6

                Rectangle {
                    width: 5
                    height: 5
                    radius: 0
                    color: notifPopupRoot.currentNotif && notifPopupRoot.currentNotif.urgency === 2 ? Theme.amber : Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: notifPopupRoot.currentNotif ? notifPopupRoot.currentNotif.appName.toUpperCase() : "SISTEMA"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.accent
                }

                Text {
                    text: "·"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.muted
                }

                Text {
                    width: Math.max(80, parent.width - 120)
                    text: notifPopupRoot.currentNotif ? notifPopupRoot.currentNotif.summary : ""
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.text
                    elide: Text.ElideRight
                }

                Text {
                    text: notifPopupRoot.queueCount > 0 ? ("+" + notifPopupRoot.queueCount) : ""
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.amber
                }
            }

            Text {
                width: parent.width
                text: notifPopupRoot.currentNotif ? notifPopupRoot.currentNotif.body : ""
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSm
                color: Theme.muted
                elide: Text.ElideRight
                visible: text.length > 0 && text !== (notifPopupRoot.currentNotif ? notifPopupRoot.currentNotif.summary : "")
            }
        }

        // Botones de acción alineados a la derecha
        Row {
            id: actionsRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            // Acciones personalizadas de la aplicación emisora
            Repeater {
                model: {
                    if (!notifPopupRoot.currentNotif || !notifPopupRoot.currentNotif.ref) return []
                    let acts = notifPopupRoot.currentNotif.ref.actions || []
                    let list = []
                    for (let i = 0; i < acts.length; i++) {
                        let a = acts[i]
                        if (a && a.identifier !== "default") list.push(a)
                    }
                    return list
                }

                Rectangle {
                    required property var modelData
                    height: 20
                    width: actTxt.implicitWidth + 12
                    radius: 0
                    color: actM.containsMouse ? Theme.accent : Theme.surfaceSubtle
                    border.color: Theme.accent
                    border.width: 1

                    Text {
                        id: actTxt
                        anchors.centerIn: parent
                        text: modelData.text || modelData.identifier || "Opción"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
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

            // Botón Descartar
            Rectangle {
                width: 76
                height: 20
                radius: 0
                color: dismissHover.containsMouse ? "#221313" : Theme.surface
                border.color: dismissHover.containsMouse ? Theme.danger : Theme.separator
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: "DESCARTAR"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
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
