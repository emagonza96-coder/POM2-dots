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
    property var allAnswers: []
    readonly property bool isIdeSurface: AgentBridge.currentSurface === "ide"

    onVisibleChanged: {
        if (visible) questionRoot.forceActiveFocus()
    }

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
        let indices = questionRoot.selectedIndices.slice()
        if (indices.length === 0 && options.length > 0 && !(currentQ.multiSelect || currentQ.is_multi_select)) {
            indices = [0]
        }
        let chosen = indices.map(i => {
            let opt = options[i]
            return typeof opt === "string" ? opt : (opt.label || opt.text || opt.value || opt.option || String(opt))
        })
        let ans = chosen.length > 0 ? (chosen.length === 1 ? chosen[0] : chosen) : ""
        let optNum = indices.length > 0 ? (indices[0] + 1) : 1

        let acc = questionRoot.allAnswers.slice()
        acc.push(ans)
        questionRoot.allAnswers = acc

        if (questionRoot.currentQIndex < questionRoot.questionsList.length - 1) {
            questionRoot.currentQIndex += 1
            questionRoot.selectedIndices = []
        } else {
            Fsm.cancelHover()
            AgentBridge.answerQuestion(qReq.requestId, questionRoot.allAnswers, optNum)
        }
    }

    focus: true
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) {
            Fsm.cancelHover()
            if (questionRoot.qReq) AgentBridge.dismissQuestion(questionRoot.qReq.requestId)
        } else if (event.key === Qt.Key_1) toggleIndex(0)
        else if (event.key === Qt.Key_2) toggleIndex(1)
        else if (event.key === Qt.Key_3) toggleIndex(2)
        else if (event.key === Qt.Key_4) toggleIndex(3)
        else if (event.key === Qt.Key_T) {
            Fsm.cancelHover()
            if (questionRoot.qReq) AgentBridge.terminal(questionRoot.qReq.requestId)
        }
    }
    Keys.onReturnPressed: submitAnswer()

    Row {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 10

        Rectangle {
            width: 40
            height: parent.height
            color: Theme.surfaceSubtle
            border.color: Theme.amber
            border.width: 1
            radius: 0

            Companion {
                anchors.centerIn: parent
                width: 34
                height: 34
            }
        }

        Item {
            width: parent.width - 50
            height: parent.height

            Column {
                id: qTopCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 4

                Row {
                    width: parent.width
                    spacing: 6

                    Rectangle {
                        width: 7; height: 7; radius: 0
                        color: Theme.amber
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: questionRoot.qReq ? questionRoot.qReq.projectName : "POM-2 Project"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                        color: Theme.text
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "· Pregunta " + (questionRoot.currentQIndex + 1) + "/" + Math.max(1, questionRoot.questionsList.length)
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSm
                        color: Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item { width: 4; height: 1 }

                    Rectangle {
                        height: 16
                        width: qAgentTag.width + 10
                        color: Theme.surfaceSubtle
                        border.color: Theme.separator
                        border.width: 1
                        radius: 0
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            id: qAgentTag
                            anchors.centerIn: parent
                            text: "[" + (questionRoot.qReq ? questionRoot.qReq.agentId : "agent") + "]"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            color: Theme.accent
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: questionRoot.currentQ ? (questionRoot.currentQ.question || questionRoot.currentQ.header || "Seleccione una opción:") : "Pregunta del agente"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                    color: Theme.text
                    wrapMode: Text.Wrap
                }

                Rectangle {
                    width: parent.width
                    height: 18
                    color: Theme.surfaceSubtle
                    border.color: Theme.separator
                    border.width: 1
                    radius: 0
                    visible: questionRoot.isIdeSurface

                    Row {
                        anchors.centerIn: parent
                        spacing: 5
                        Text { text: "󰘥"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.amber }
                        Text { text: "Cuestionario interactivo activo en el chat de Antigravity IDE"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.muted }
                    }
                }
            }

            Rectangle {
                id: optContainer
                anchors.top: qTopCol.bottom
                anchors.topMargin: 4
                anchors.bottom: qBottomRow.top
                anchors.bottomMargin: 6
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 4
                radius: 0
                color: Theme.surfaceSubtle
                border.color: Theme.separator
                border.width: 1
                clip: true

                Flickable {
                    id: optFlickable
                    anchors.fill: parent
                    anchors.margins: 4
                    contentWidth: width
                    contentHeight: optCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: optCol
                        width: parent.width
                        spacing: 3

                        Repeater {
                            model: (questionRoot.currentQ && questionRoot.currentQ.options) ? questionRoot.currentQ.options : []

                            Rectangle {
                                id: optDelegate
                                required property var modelData
                                required property int index
                                width: optCol.width
                                height: Math.max(22, optRow.implicitHeight + 4)
                                radius: 0

                                readonly property bool isSelected: questionRoot.selectedIndices.includes(index)
                                readonly property string optLabel: typeof modelData === "string" ? modelData : (modelData.label || modelData.text || modelData.option || "")
                                readonly property string optDesc: typeof modelData === "string" ? "" : (modelData.description || "")
                                readonly property bool isMulti: !!(questionRoot.currentQ && (questionRoot.currentQ.multiSelect || questionRoot.currentQ.is_multi_select))

                                color: isSelected ? "#142416" : (optMouse.containsMouse ? Theme.surface : "transparent")
                                border.color: isSelected ? Theme.accent : (optMouse.containsMouse ? Theme.border : "transparent")
                                border.width: 1

                                Row {
                                    id: optRow
                                    width: parent.width - 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 4
                                    spacing: 6

                                    Text {
                                        text: optDelegate.isMulti ? (optDelegate.isSelected ? "[x]" : "[ ]") : (optDelegate.isSelected ? "(●)" : "( )")
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSizeSm
                                        font.bold: true
                                        color: optDelegate.isSelected ? Theme.accent : Theme.muted
                                        anchors.top: parent.top
                                        anchors.topMargin: 1
                                    }

                                    Column {
                                        width: parent.width - 24
                                        spacing: 2

                                        Text {
                                            width: parent.width
                                            text: (index + 1) + ". " + optDelegate.optLabel
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSm
                                            font.bold: optDelegate.isSelected
                                            color: optDelegate.isSelected ? Theme.text : Theme.muted
                                            wrapMode: Text.Wrap
                                        }

                                        Text {
                                            width: parent.width
                                            text: optDelegate.optDesc
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSm
                                            color: Theme.muted
                                            wrapMode: Text.Wrap
                                            visible: optDelegate.optDesc.length > 0
                                        }
                                    }
                                }

                                MouseArea {
                                    id: optMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: questionRoot.toggleIndex(index)
                                }
                            }
                        }
                    }
                }
            }

            Row {
                id: qBottomRow
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 12
                height: 22
                spacing: 8
                layoutDirection: Qt.RightToLeft

                Rectangle {
                    width: questionRoot.isIdeSurface ? 168 : 96
                    height: 22
                    radius: 0
                    color: submitM.containsMouse ? Theme.accent : Theme.border
                    border.color: Theme.accent
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            text: questionRoot.isIdeSurface ? "󰆍" : ""
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            color: Theme.bg
                            visible: questionRoot.isIdeSurface
                        }
                        Text {
                            text: questionRoot.isIdeSurface ? "Foco IDE (⏎)" : ((questionRoot.currentQIndex < questionRoot.questionsList.length - 1) ? "Next (⏎)" : "Submit (⏎)")
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: true
                            color: Theme.bg
                        }
                    }

                    MouseArea {
                        id: submitM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: questionRoot.submitAnswer()
                    }
                }

                Rectangle {
                    width: questionRoot.isIdeSurface ? 116 : 106
                    height: 22
                    radius: 0
                    color: qTermM.containsMouse ? Theme.surfaceSubtle : Theme.surface
                    border.color: qTermM.containsMouse ? Theme.amber : Theme.separator
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Text { text: questionRoot.isIdeSurface ? "󰅖" : "󰞷"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.amber }
                        Text { text: questionRoot.isIdeSurface ? "Descartar (Esc)" : "Terminal (T)"; font.family: Theme.font; font.pixelSize: Theme.fontSizeSm; color: Theme.text }
                    }

                    MouseArea {
                        id: qTermM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Fsm.cancelHover()
                            if (questionRoot.isIdeSurface) {
                                if (questionRoot.qReq) AgentBridge.dismissQuestion(questionRoot.qReq.requestId)
                            } else {
                                if (questionRoot.qReq) AgentBridge.terminal(questionRoot.qReq.requestId)
                            }
                        }
                    }
                }
            }
        }
    }
}