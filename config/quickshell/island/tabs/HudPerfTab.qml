import QtQuick
import Quickshell
import "../.."
import "../../components"

Item {
    id: hudPerfRoot
    anchors.fill: parent

    Component.onCompleted: {
        if (visible) SysStats.registerClient()
    }
    Component.onDestruction: {
        if (visible) SysStats.unregisterClient()
    }
    onVisibleChanged: {
        if (visible) SysStats.registerClient()
        else SysStats.unregisterClient()
    }

    Row {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 8

        Repeater {
            model: [
                {
                    code: "SYS // CPU_LOAD",
                    label: "CPU USO",
                    val: SysStats.cpuUsage,
                    disp: SysStats.cpuDisplay,
                    warn: SysStats.cpuWarn
                },
                {
                    code: "MEM // RAM_ALLOC",
                    label: "RAM USO",
                    val: SysStats.ramUsage,
                    disp: SysStats.ramDisplay,
                    warn: SysStats.ramUsage >= 0.85
                },
                {
                    code: "THM // CPU_THERM",
                    label: "CPU TEMP",
                    val: SysStats.cpuTemp,
                    disp: SysStats.cpuTempDisplay,
                    warn: SysStats.cpuTempWarn
                },
                {
                    code: "THM // GPU_THERM",
                    label: "GPU TEMP",
                    val: SysStats.gpuTemp,
                    disp: SysStats.gpuTempDisplay,
                    warn: SysStats.gpuTemp >= 0.80
                }
            ]

            Rectangle {
                id: mCard
                required property var modelData
                width: (hudPerfRoot.width - 12 - (3 * 8)) / 4
                height: parent.height
                radius: 0
                color: Theme.surfaceSubtle
                border.color: mCard.modelData.warn ? Theme.amber : Theme.separator
                border.width: 1

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        text: mCard.modelData.code
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: true
                        color: Theme.muted
                    }

                    Item {
                        width: parent.width
                        height: 18

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: mCard.modelData.label
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: Theme.text
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: mCard.modelData.disp
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: mCard.modelData.warn ? Theme.amber : Theme.accent
                        }
                    }

                    SegBar {
                        width: parent.width
                        value: mCard.modelData.val
                        segments: 10
                        blockWidth: Math.max(2, (parent.width - 18) / 10)
                        blockHeight: 8
                        activeColor: mCard.modelData.warn ? Theme.amber : Theme.accent
                        inactiveColor: "#0d180f"
                    }
                }
            }
        }
    }
}
