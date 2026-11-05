import QtQuick
import Quickshell
import ".."

Item {
    id: notifIndicator
    width: contentRow.implicitWidth
    height: 26

    readonly property bool hasUnread: Notifs.unreadCount > 0
    readonly property bool isDnd: Notifs.dnd

    signal clicked()

    Row {
        id: contentRow
        spacing: 4
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: iconText
            text: notifIndicator.isDnd ? "\uf070" : (notifIndicator.hasUnread ? "\ue967" : "\ue91f")
            font.family: notifIndicator.isDnd ? Theme.font : Theme.iconFont
            font.pixelSize: Theme.fontSizeLg
            color: notifIndicator.isDnd ? Theme.muted : (notifIndicator.hasUnread ? Theme.amber : Theme.muted)
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Text {
            id: countText
            visible: notifIndicator.hasUnread
            text: Notifs.unreadCount.toString()
            font.family: Theme.font
            font.pixelSize: 10
            font.bold: true
            color: Theme.amber
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: notifIndicator.clicked()
    }
}
