import QtQuick
import Quickshell
import "../.."

Item {
    id: notifsTabRoot
    anchors.fill: parent

    Column {
        anchors.fill: parent
        spacing: 8

        // Barra superior de estado y control
        Item {
            width: parent.width
            height: 24

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    text: "[NOTIF // BANDEJA HISTÓRICA]"
                    font.family: Theme.font
                    font.pixelSize: 8
                    font.bold: true
                    color: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "(" + Notifs.unreadCount + " no leídas)"
                    font.family: Theme.font
                    font.pixelSize: 8
                    font.bold: true
                    color: Notifs.unreadCount > 0 ? Theme.amber : Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                // Botón DND
                Rectangle {
                    width: 58
                    height: 20
                    radius: 2
                    color: dndMouse.containsMouse ? Theme.separator : (Notifs.dnd ? "#24180c" : "transparent")
                    border.width: 1
                    border.color: Notifs.dnd ? Theme.amber : Theme.separator

                    Text {
                        anchors.centerIn: parent
                        text: Notifs.dnd ? "DND: ON" : "DND: OFF"
                        font.family: Theme.font
                        font.pixelSize: 7
                        font.bold: true
                        color: Notifs.dnd ? Theme.amber : Theme.text
                    }

                    MouseArea {
                        id: dndMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifs.toggleDnd()
                    }
                }

                // Botón Limpiar Todo
                Rectangle {
                    width: 64
                    height: 20
                    radius: 2
                    visible: Notifs.history.length > 0 || Notifs.unreadCount > 0
                    color: clearMouse.containsMouse ? "#24180c" : "#112213"
                    border.width: 1
                    border.color: clearMouse.containsMouse ? Theme.amber : Theme.separator

                    Text {
                        anchors.centerIn: parent
                        text: "LIMPIAR TODO"
                        font.family: Theme.font
                        font.pixelSize: 7
                        font.bold: true
                        color: clearMouse.containsMouse ? Theme.amber : Theme.text
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifs.clearAll()
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.separator
        }

        // Lista de notificaciones
        Item {
            width: parent.width
            height: parent.height - 34
            clip: true

            Flickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: notifCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: notifCol
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: Notifs.history

                        Rectangle {
                            width: notifCol.width
                            height: itemCol.implicitHeight + 10
                            radius: 0
                            color: "#050d06"
                            border.width: 1
                            border.color: modelData.urgency === 2 ? Theme.amber : Theme.separator

                            Column {
                                id: itemCol
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 3

                                Row {
                                    width: parent.width
                                    spacing: 6

                                    Text {
                                        text: "[" + (modelData.appName || "SYS").toUpperCase() + "]"
                                        font.family: Theme.font
                                        font.pixelSize: 8
                                        font.bold: true
                                        color: modelData.urgency === 2 ? Theme.amber : Theme.accent
                                    }

                                    Text {
                                        text: {
                                            if (!modelData.timestamp) return ""
                                            let s = Math.round((Date.now() - modelData.timestamp) / 1000)
                                            if (s < 60) return "hace " + s + "s"
                                            let m = Math.floor(s / 60)
                                            if (m < 60) return "hace " + m + "m"
                                            let h = Math.floor(m / 60)
                                            return "hace " + h + "h"
                                        }
                                        font.family: Theme.font
                                        font.pixelSize: 7
                                        color: Theme.muted
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                Text {
                                    text: modelData.summary || ""
                                    font.family: Theme.font
                                    font.pixelSize: 9
                                    font.bold: true
                                    color: Theme.text
                                    elide: Text.ElideRight
                                    width: parent.width
                                    visible: text.length > 0
                                }

                                Text {
                                    text: modelData.body || ""
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    color: Theme.muted
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                    width: parent.width
                                    visible: text.length > 0
                                }
                            }
                        }
                    }

                    // Estado vacío
                    Item {
                        width: parent.width
                        height: 120
                        visible: Notifs.history.length === 0

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "󰄬"
                                font.family: Theme.font
                                font.pixelSize: 22
                                color: Theme.separator
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "SIN NOTIFICACIONES PENDIENTES"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: Theme.muted
                            }
                        }
                    }
                }
            }
        }
    }
}
