import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"

Item {
    id: hudPwrRoot
    anchors.fill: parent

    Process { id: pwrActionProc }

    Row {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 8

        Repeater {
            model: [
                {
                    key: "suspend",
                    icon: "󰒲",
                    label: "SUSPEND",
                    desc: "Sleep RAM",
                    cmd: ["systemctl", "suspend"],
                    isDanger: false
                },
                {
                    key: "lock",
                    icon: "󰌾",
                    label: "LOCK",
                    desc: "Hyprlock",
                    cmd: ["hyprlock"],
                    isDanger: false
                },
                {
                    key: "reboot",
                    icon: "󰜉",
                    label: "REBOOT",
                    desc: "Reiniciar",
                    cmd: ["systemctl", "reboot"],
                    isDanger: false
                },
                {
                    key: "shutdown",
                    icon: "󰐥",
                    label: "SHUTDOWN",
                    desc: "Apagar",
                    cmd: ["systemctl", "poweroff"],
                    isDanger: true
                }
            ]

            Rectangle {
                id: tile
                required property var modelData
                width: (hudPwrRoot.width - 12 - (3 * 8)) / 4
                height: parent.height
                radius: 0
                color: {
                    if (tileMouse.containsMouse) {
                        return tile.modelData.isDanger ? "#2b1010" : Theme.surface
                    }
                    return Theme.surfaceSubtle
                }
                border.color: {
                    if (tileMouse.containsMouse) {
                        return tile.modelData.isDanger ? Theme.danger : Theme.accent
                    }
                    return tile.modelData.isDanger ? "#3b1e1e" : Theme.separator
                }
                border.width: 1

                Row {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: tile.modelData.icon
                        font.family: Theme.font
                        font.pixelSize: 16
                        color: tileMouse.containsMouse ? (tile.modelData.isDanger ? Theme.danger : Theme.accent) : (tile.modelData.isDanger ? Theme.danger : Theme.text)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: tile.modelData.label
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: tileMouse.containsMouse ? (tile.modelData.isDanger ? Theme.danger : Theme.accent) : Theme.text
                        }

                        Text {
                            text: tile.modelData.desc
                            font.family: Theme.font
                            font.pixelSize: 7
                            color: Theme.muted
                        }
                    }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        pwrActionProc.exec(tile.modelData.cmd)
                    }
                }
            }
        }
    }
}
