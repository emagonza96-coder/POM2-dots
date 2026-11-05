import QtQuick
import Quickshell
import ".."

Item {
    id: questionRoot
    anchors.fill: parent

    readonly property var qReq: AgentBridge.currentQuestion
    readonly property var questionsList: (qReq && qReq.questions && qReq.questions.length > 0) ? qReq.questions : []
    property int currentQIndex: 0
    readonly property var currentQ: questionsList.length > currentQIndex ? questionsList[currentQIndex] : null

    property var selectedIndices: []

    onCurrentQChanged: {
        selectedIndices = []
    }

    function toggleIndex(idx) {
        if (!currentQ) return
        let multi = !!(currentQ.multiSelect || currentQ.is_multi_select)
        let list = questionRoot.selectedIndices.slice()
        let pos = list.indexOf(idx)
        if (pos >= 0) {
            list.splice(pos, 1)
        } else {
            if (multi) {
                list.push(idx)
            } else {
                list = [idx]
            }
        }
        questionRoot.selectedIndices = list
    }

    function submitAnswer() {
        if (!qReq || !currentQ) return
        let options = currentQ.options || []
        let chosen = questionRoot.selectedIndices.map(i => {
            let opt = options[i]
            return typeof opt === "string" ? opt : (opt.label || opt.value || String(opt))
        })
        AgentBridge.answerQuestion(qReq.requestId, chosen)
    }

    focus: true
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_1) toggleIndex(0)
        else if (event.key === Qt.Key_2) toggleIndex(1)
        else if (event.key === Qt.Key_3) toggleIndex(2)
        else if (event.key === Qt.Key_4) toggleIndex(3)
        else if (event.key === Qt.Key_T) {
            if (questionRoot.qReq) AgentBridge.terminal(questionRoot.qReq.requestId)
        }
    }
    Keys.onReturnPressed: submitAnswer()

    Row {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 12

        // Companion lateral
        Rectangle {
            width: 52
            height: parent.height
            color: "#0a140b"
            border.color: Theme.amber
            border.width: 1
            radius: 4

            Companion {
                anchors.centerIn: parent
                width: 44
                height: 44
            }
        }

        // Columna principal
        Column {
            width: parent.width - 64
            height: parent.height
            spacing: 6

            // Header
            Row {
                width: parent.width
                spacing: 6

                Rectangle {
                    width: 7; height: 7; radius: 4
                    color: Theme.amber
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: questionRoot.qReq ? questionRoot.qReq.projectName : "POM-2 Project"
                    font.family: Theme.font
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.text
                    elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "· Question " + (questionRoot.currentQIndex + 1) + "/" + Math.max(1, questionRoot.questionsList.length)
                    font.family: Theme.font
                    font.pixelSize: 9
                    color: Theme.muted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Item { width: 4; height: 1 }

                Rectangle {
                    height: 16
                    width: qAgentTag.width + 10
                    color: "#142416"
                    border.color: Theme.separator
                    border.width: 1
                    radius: 3
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: qAgentTag
                        anchors.centerIn: parent
                        text: "[" + (questionRoot.qReq ? questionRoot.qReq.agentId : "agent") + "]"
                        font.family: Theme.font
                        font.pixelSize: 8
                        color: Theme.accent
                    }
                }
            }

            // Pregunta
            Text {
                width: parent.width
                text: questionRoot.currentQ ? (questionRoot.currentQ.question || questionRoot.currentQ.header || "Seleccione una opción:") : "Pregunta del agente"
                font.family: Theme.font
                font.pixelSize: 9
                font.bold: true
                color: Theme.text
                elide: Text.ElideRight
            }

            // Lista de opciones interactivas
            Rectangle {
                width: parent.width
                height: 72
                radius: 4
                color: "#081109"
                border.color: Theme.separator
                border.width: 1
                clip: true

                Column {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 2

                    Repeater {
                        model: (questionRoot.currentQ && questionRoot.currentQ.options) ? questionRoot.currentQ.options.slice(0, 4) : []

                        Item {
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: 16

                            readonly property bool isSelected: questionRoot.selectedIndices.includes(index)
                            readonly property string optLabel: typeof modelData === "string" ? modelData : (modelData.label || "")
                            readonly property string optDesc: typeof modelData === "string" ? "" : (modelData.description || "")

                            readonly property bool isMulti: !!(questionRoot.currentQ && (questionRoot.currentQ.multiSelect || questionRoot.currentQ.is_multi_select))

                            Row {
                                anchors.fill: parent
                                spacing: 6

                                Text {
                                    text: isMulti ? (isSelected ? "[x]" : "[ ]") : (isSelected ? "(●)" : "( )")
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    font.bold: true
                                    color: isSelected ? Theme.accent : Theme.muted
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: (index + 1) + ". " + optLabel
                                    font.family: Theme.font
                                    font.pixelSize: 8
                                    font.bold: isSelected
                                    color: isSelected ? Theme.text : Theme.muted
                                    elide: Text.ElideRight
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: optDesc ? ("(" + optDesc + ")") : ""
                                    font.family: Theme.font
                                    font.pixelSize: 7
                                    color: Theme.separator
                                    elide: Text.ElideRight
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: optDesc !== ""
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: questionRoot.toggleIndex(index)
                            }
                        }
                    }
                }
            }

            // Fila de botones
            Row {
                width: parent.width
                spacing: 8
                anchors.right: parent.right

                Rectangle {
                    width: 130
                    height: 22
                    radius: 4
                    color: qTermM.containsMouse ? "#1c1f13" : Theme.surface
                    border.color: qTermM.containsMouse ? Theme.amber : Theme.separator
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Text { text: "󰞷"; font.family: Theme.font; font.pixelSize: 8; color: Theme.amber }
                        Text { text: "Reply in terminal (T)"; font.family: Theme.font; font.pixelSize: 8; color: Theme.text }
                    }

                    MouseArea {
                        id: qTermM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (questionRoot.qReq) AgentBridge.terminal(questionRoot.qReq.requestId)
                        }
                    }
                }

                Rectangle {
                    width: 90
                    height: 22
                    radius: 4
                    color: submitM.containsMouse ? Theme.accent : Theme.border
                    border.color: Theme.accent
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "Submit (⏎)"
                        font.family: Theme.font
                        font.pixelSize: 8
                        font.bold: true
                        color: Theme.bg
                    }

                    MouseArea {
                        id: submitM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: questionRoot.submitAnswer()
                    }
                }
            }
        }
    }
}

