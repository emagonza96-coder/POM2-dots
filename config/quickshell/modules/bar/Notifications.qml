import Quickshell
import QtQuick
import "../.."

Item {
    id: notifRoot
    width: row.width
    height: 26

    readonly property bool hasUnread: Notifs.unreadCount > 0
    readonly property bool isDnd: Notifs.dnd

    signal clicked()

    Row {
        id: row
        spacing: 3
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: notifIcon
            font.family: notifRoot.isDnd ? Theme.font : Theme.iconFont
            font.pixelSize: Theme.fontSizeLg
            color: notifRoot.isDnd ? Theme.muted : (notifRoot.hasUnread ? Theme.amber : Theme.text)
            text: notifRoot.isDnd ? "\uf070" : (notifRoot.hasUnread ? "\ue920" : "\ue91f")
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Text {
            id: notifCount
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeLg
            color: Theme.amber
            visible: notifRoot.hasUnread
            text: Notifs.unreadCount.toString()
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Pulso al cambiar número de no leídas
    Connections {
        target: Notifs
        function onUnreadCountChanged() {
            if (Notifs.unreadCount > 0) {
                bounceAnim.restart()
            }
        }
    }

    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: notifIcon; property: "scale"; to: 1.3; duration: 120; easing.type: Easing.OutBack }
        NumberAnimation { target: notifIcon; property: "scale"; to: 1.0; duration: 180; easing.type: Easing.OutElastic }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            notifRoot.clicked()
            // Si el dashboard está presente, se puede abrir la pestaña de notifs
        }
    }
}
