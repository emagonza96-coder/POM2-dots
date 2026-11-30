import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Item {
    id: chatCardRoot
    anchors.fill: parent

    property string streamContent: AgentBridge.chatStreamText || "Esperando consulta al CLI..."
    property bool streaming: AgentBridge.isChatStreaming

    Process {
        id: chatProc
        stdout: StdioCollector {
            id: chatCollector
            onTextChanged: {
                AgentBridge.chatStreamText = chatCollector.text
            }
        }
        onStarted: {
            AgentBridge.isChatStreaming = true
        }
        onExited: {
            AgentBridge.isChatStreaming = false
        }
    }

    Process {
        id: runTermProc
    }

    function sendPrompt(query) {
        if (!query || query.trim().length === 0) return
        AgentBridge.chatStreamText = ""
        AgentBridge.isChatStreaming = true
        chatProc.running = false
        chatProc.command = [
            "bash", "-c",
            "if command -v claude >/dev/null 2>&1; then exec claude -p \"$1\" 2>&1; elif command -v gemini >/dev/null 2>&1; then exec gemini -p \"$1\" 2>&1; else echo 'CLI claude/gemini no disponible'; fi",
            "_", query
        ]
        chatProc.running = true
    }

    Component.onCompleted: {
        if (AgentBridge.pendingChatPrompt && AgentBridge.pendingChatPrompt.length > 0) {
            let p = AgentBridge.pendingChatPrompt
            AgentBridge.pendingChatPrompt = ""
            sendPrompt(p)
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 6

        // Header
        Item {
            width: parent.width
            height: 18

            Row {
                anchors.left: parent.left
                anchors.right: closeBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Rectangle {
                    width: 7; height: 7; radius: 4
                    color: chatCardRoot.streaming ? Theme.accent : Theme.separator
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "AI // CHAT STREAM"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: chatCardRoot.streaming ? "CLI Transmitiendo..." : "CLI en línea"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Rectangle {
                id: closeBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 52
                height: 18
                radius: 0
                color: "transparent"
                border.color: Theme.separator
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: "CLOSE"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSm
                    color: Theme.muted
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Fsm.chatOpen = false
                }
            }
        }

        // Streaming text output (§11.2)
        Rectangle {
            width: parent.width
            height: parent.height - 56
            radius: 6
            color: "#0a140b"
            border.color: Theme.separator
            border.width: 1
            clip: true

            Flickable {
                id: chatFlick
                anchors.fill: parent
                anchors.margins: 6
                contentWidth: width
                contentHeight: chatTextCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: chatTextCol
                    width: chatFlick.width
                    spacing: 4

                    Text {
                        width: parent.width
                        text: chatCardRoot.streamContent + (chatCardRoot.streaming ? " █" : "")
                        font.family: Theme.font
                        font.pixelSize: 9
                        color: Theme.text
                        wrapMode: Text.Wrap
                    }

                    // Mini-botones de acción si detecta bloque de código (§11.2)
                    Row {
                        spacing: 6
                        visible: chatCardRoot.streamContent.includes("```") || chatCardRoot.streamContent.includes("sudo ") || chatCardRoot.streamContent.includes("git ")

                        Rectangle {
                            width: 52
                            height: 18
                            radius: 0
                            color: Theme.surfaceSubtle
                            border.color: Theme.separator
                            border.width: 1

                            Text { anchors.centerIn: parent; text: "COPY"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.accent }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    runTermProc.running = false
                                    runTermProc.command = ["wl-copy", chatCardRoot.streamContent]
                                    runTermProc.running = true
                                }
                            }
                        }

                        Rectangle {
                            width: 100
                            height: 18
                            radius: 0
                            color: Theme.surfaceSubtle
                            border.color: Theme.separator
                            border.width: 1

                            Text { anchors.centerIn: parent; text: "RUN IN TERMINAL"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.amber }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    runTermProc.running = false
                                    runTermProc.command = ["hyprctl", "dispatch", "focuswindow", "class:^(kitty)$"]
                                    runTermProc.running = true
                                }
                            }
                        }
                    }
                }
            }
        }

        // Input de prompt al fondo (§11.1)
        Rectangle {
            width: parent.width
            height: 24
            radius: 4
            color: "#0e180f"
            border.color: chatInput.activeFocus ? Theme.accent : Theme.separator
            border.width: 1

            Row {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 6

                Text {
                    text: "›"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                TextInput {
                    id: chatInput
                    width: parent.width - 36
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.text
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true

                    Text {
                        text: "Ask anything via CLI... [⏎]"
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.separator
                        visible: !chatInput.text && !chatInput.activeFocus
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    onAccepted: {
                        if (text.trim().length > 0) {
                            chatCardRoot.sendPrompt(text.trim())
                            text = ""
                        }
                    }
                }

                Rectangle {
                    width: 18
                    height: 16
                    radius: 2
                    color: Theme.border
                    anchors.verticalCenter: parent.verticalCenter

                    Text { anchors.centerIn: parent; text: "⏎"; font.pixelSize: 7; color: Theme.bg }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: chatInput.accepted()
                    }
                }
            }
        }
    }
}

