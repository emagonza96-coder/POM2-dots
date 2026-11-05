import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"

Item {
    id: dashTabRoot
    anchors.fill: parent

    property real currentBright: 0.75
    property string weatherTemp: "--°C"
    property string weatherIcon: "󰖐"
    property string weatherCondition: "Consultando..."

    Process {
        id: actionProc
    }

    // Inicializar brillo
    Process {
        id: initBrightProc
        command: ["brightnessctl", "g"]
        stdout: StdioCollector { id: curBrightCollector }
        onExited: {
            let cur = parseFloat(curBrightCollector.text.trim()) || 0
            if (maxBrightProc.maxVal > 0) {
                dashTabRoot.currentBright = cur / maxBrightProc.maxVal
            }
        }
    }

    Process {
        id: maxBrightProc
        property real maxVal: 255
        command: ["brightnessctl", "m"]
        stdout: StdioCollector { id: maxBrightCollector }
        onExited: {
            let m = parseFloat(maxBrightCollector.text.trim()) || 255
            maxBrightProc.maxVal = m
            initBrightProc.running = true
        }
    }

    // Proceso Clima (wttr.in)
    Process {
        id: weatherProc
        command: ["curl", "-s", "https://wttr.in/Puebla?format=%25t+%25C"]
        stdout: StdioCollector { id: weatherCollector }
        onExited: {
            let raw = weatherCollector.text.trim()
            if (!raw) return
            let clean = raw.replace(/\+/g, "")
            let parts = clean.split(" ")
            dashTabRoot.weatherTemp = parts[0]
            let cond = parts.slice(1).join(" ")
            dashTabRoot.weatherCondition = cond ? (cond.charAt(0).toUpperCase() + cond.slice(1)) : "Despejado"
            let lower = cond.toLowerCase()
            let icon = "󰖐"
            if (lower.includes("sunny") || lower.includes("clear"))        icon = "󰖙"
            else if (lower.includes("cloud") || lower.includes("overcast")) icon = "󰖐"
            else if (lower.includes("rain") || lower.includes("drizzle") ||
                     lower.includes("shower"))                              icon = "󰖖"
            else if (lower.includes("snow"))                               icon = "󰼶"
            else if (lower.includes("thunder") || lower.includes("storm")) icon = "󰖓"
            dashTabRoot.weatherIcon = icon
        }
    }

    Timer {
        id: weatherTimer
        interval: 300000
        running: dashTabRoot.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!weatherProc.running) weatherProc.running = true
        }
    }

    Component.onCompleted: {
        maxBrightProc.running = true
    }

    Row {
        anchors.fill: parent
        spacing: 8

        // COLUMNA 1 (IZQUIERDA): SLIDER VERTICAL DE BRILLO
        TacticalVerticalSlider {
            id: brightSlider
            width: 68
            height: parent.height
            icon: "󰃠"
            label: "BRILLO"
            code: "DISP // BRI"
            value: dashTabRoot.currentBright
            onMoved: (val) => {
                dashTabRoot.currentBright = val
                actionProc.exec(["brightnessctl", "set", Math.round(val * 100) + "%"])
            }
            onCommitted: (val) => {
                dashTabRoot.currentBright = val
                actionProc.exec(["brightnessctl", "set", Math.round(val * 100) + "%"])
            }
        }

        Column {
            width: dashTabRoot.width - brightSlider.width - 8
            height: dashTabRoot.height
            spacing: 6

            // TARJETA DE CLIMA (METEO)
            Rectangle {
                id: weatherCard
                width: parent.width
                height: 44
                radius: 0
                color: "#081109"
                border.color: Theme.separator
                border.width: 1

                // Esquinas iluminadas POM-2
                Rectangle { width: 5; height: 1; color: Theme.accent; anchors.top: parent.top; anchors.left: parent.left }
                Rectangle { width: 1; height: 5; color: Theme.accent; anchors.top: parent.top; anchors.left: parent.left }
                Rectangle { width: 5; height: 1; color: Theme.accent; anchors.top: parent.top; anchors.right: parent.right }
                Rectangle { width: 1; height: 5; color: Theme.accent; anchors.top: parent.top; anchors.right: parent.right }
                Rectangle { width: 5; height: 1; color: Theme.accent; anchors.bottom: parent.bottom; anchors.left: parent.left }
                Rectangle { width: 1; height: 5; color: Theme.accent; anchors.bottom: parent.bottom; anchors.left: parent.left }
                Rectangle { width: 5; height: 1; color: Theme.accent; anchors.bottom: parent.bottom; anchors.right: parent.right }
                Rectangle { width: 1; height: 5; color: Theme.accent; anchors.bottom: parent.bottom; anchors.right: parent.right }

                Row {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 8

                    Text {
                        text: dashTabRoot.weatherIcon
                        font.family: Theme.font
                        font.pixelSize: 18
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        width: parent.width - 28

                        Text {
                            text: "[ENV // METEO]"
                            font.family: Theme.font
                            font.pixelSize: 7
                            font.bold: true
                            color: Theme.muted
                        }

                        Text {
                            text: dashTabRoot.weatherTemp + " · " + dashTabRoot.weatherCondition
                            font.family: Theme.font
                            font.pixelSize: 8
                            font.bold: true
                            color: Theme.text
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }
                }
            }

            Row {
                spacing: 6
                Text {
                    text: "[PWR // CONTROL]"
                    font.family: Theme.font
                    font.pixelSize: 8
                    font.bold: true
                    color: Theme.muted
                }
            }

            // GRID 2x2 BOTONES DE ENERGÍA
            Grid {
                width: parent.width
                columns: 2
                spacing: 6

                // SUSPEND
                Rectangle {
                    id: suspCard
                    width: (parent.width - 6) / 2
                    height: 98
                    radius: 0
                    color: suspMouse.containsMouse ? "#112213" : "#081109"
                    border.color: suspMouse.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    readonly property color cornerColor: suspMouse.containsMouse ? Theme.accent : Theme.border
                    Rectangle { width: 5; height: 1; color: suspCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: suspCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: suspCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: suspCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 5; height: 1; color: suspCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: suspCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: suspCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: suspCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }

                    Column {
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰒲"
                            font.family: Theme.font
                            font.pixelSize: 18
                            color: suspMouse.containsMouse ? Theme.accent : Theme.text
                        }
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "SUSPEND"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: suspMouse.containsMouse ? Theme.accent : Theme.text
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "SLEEP // RAM"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.muted
                            }
                        }
                    }

                    MouseArea {
                        id: suspMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: actionProc.exec(["systemctl", "suspend"])
                    }
                }

                // LOCK
                Rectangle {
                    id: lockCard
                    width: (parent.width - 6) / 2
                    height: 98
                    radius: 0
                    color: lockMouse.containsMouse ? "#112213" : "#081109"
                    border.color: lockMouse.containsMouse ? Theme.accent : Theme.separator
                    border.width: 1

                    readonly property color cornerColor: lockMouse.containsMouse ? Theme.accent : Theme.border
                    Rectangle { width: 5; height: 1; color: lockCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: lockCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: lockCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: lockCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 5; height: 1; color: lockCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: lockCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: lockCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: lockCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }

                    Column {
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰌾"
                            font.family: Theme.font
                            font.pixelSize: 18
                            color: lockMouse.containsMouse ? Theme.accent : Theme.text
                        }
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "LOCK"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: lockMouse.containsMouse ? Theme.accent : Theme.text
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "SESSION // LOCK"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.muted
                            }
                        }
                    }

                    MouseArea {
                        id: lockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: actionProc.exec(["bash", "-c", "hyprlock || swaylock"])
                    }
                }

                // REBOOT
                Rectangle {
                    id: rebtCard
                    width: (parent.width - 6) / 2
                    height: 98
                    radius: 0
                    color: rebtMouse.containsMouse ? "#24180c" : "#081109"
                    border.color: rebtMouse.containsMouse ? Theme.amber : Theme.separator
                    border.width: 1

                    readonly property color cornerColor: rebtMouse.containsMouse ? Theme.amber : Theme.border
                    Rectangle { width: 5; height: 1; color: rebtCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: rebtCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: rebtCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: rebtCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 5; height: 1; color: rebtCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: rebtCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: rebtCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: rebtCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }

                    Column {
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰑐"
                            font.family: Theme.font
                            font.pixelSize: 18
                            color: rebtMouse.containsMouse ? Theme.amber : Theme.text
                        }
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "REBOOT"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: rebtMouse.containsMouse ? Theme.amber : Theme.text
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "SYSTEM // WARM"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.muted
                            }
                        }
                    }

                    MouseArea {
                        id: rebtMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: actionProc.exec(["systemctl", "reboot"])
                    }
                }

                // SHUTDOWN
                Rectangle {
                    id: shutCard
                    width: (parent.width - 6) / 2
                    height: 98
                    radius: 0
                    color: shutMouse.containsMouse ? "#240d0d" : "#081109"
                    border.color: shutMouse.containsMouse ? Theme.danger : Theme.separator
                    border.width: 1

                    readonly property color cornerColor: shutMouse.containsMouse ? Theme.danger : Theme.border
                    Rectangle { width: 5; height: 1; color: shutCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: shutCard.cornerColor; anchors.top: parent.top; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: shutCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: shutCard.cornerColor; anchors.top: parent.top; anchors.right: parent.right }
                    Rectangle { width: 5; height: 1; color: shutCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 1; height: 5; color: shutCard.cornerColor; anchors.bottom: parent.bottom; anchors.left: parent.left }
                    Rectangle { width: 5; height: 1; color: shutCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }
                    Rectangle { width: 1; height: 5; color: shutCard.cornerColor; anchors.bottom: parent.bottom; anchors.right: parent.right }

                    Column {
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰐥"
                            font.family: Theme.font
                            font.pixelSize: 18
                            color: shutMouse.containsMouse ? Theme.danger : Theme.text
                        }
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "SHUTDOWN"
                                font.family: Theme.font
                                font.pixelSize: 8
                                font.bold: true
                                color: shutMouse.containsMouse ? Theme.danger : Theme.text
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "POWER // OFF"
                                font.family: Theme.font
                                font.pixelSize: 7
                                color: Theme.muted
                            }
                        }
                    }

                    MouseArea {
                        id: shutMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: actionProc.exec(["systemctl", "poweroff"])
                    }
                }
            }
        }
    }
}
