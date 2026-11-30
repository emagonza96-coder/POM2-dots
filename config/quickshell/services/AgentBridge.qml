pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import ".."
import "."

Item {
    id: bridgeRoot

    // Lista de peticiones pendientes (bloqueantes)
    property var pendingRequests: []
    readonly property var currentRequest: pendingRequests.length > 0 ? pendingRequests[0] : null

    // Solicitud actual de pregunta interactiva (AskUserQuestion §9.3)
    readonly property var currentQuestion: (currentRequest && (currentRequest.eventType === "AskUserQuestion" || currentRequest.toolName === "AskUserQuestion")) ? currentRequest : null

    // Peticiones ya respondidas o descartadas para evitar resurrección en sync (§9.3)
    property var handledRequestIds: []

    // Reglas en memoria para "Always" (§9.2): [{ sessionId, toolName, commandPrefix }]
    property var sessionRules: []

    // Archivos modificados acumulados en la sesión
    property var filesModified: []

    // Último evento recibido y telemetría en vivo
    property var lastEvent: null
    property var recentHistory: []
    property var lastStoppedSession: null

    property bool isAgentWorking: false
    property string currentAgent: ""
    property string currentProject: ""
    property string currentTool: ""
    property string currentTarget: ""
    property int currentStep: 0
    property int totalSteps: 0
    property string currentSurface: "ide"

    // Chat integrado (§11)
    property string chatStreamText: ""
    property bool isChatStreaming: false

    // Drag & Drop archivo arrastrado (§10.3)
    property var droppedFile: null

    // Visor de Código en Vivo & Pipeline (§13)
    property var stepPipeline: []
    property var liveCodeSnippet: null
    property var liveBashOutput: null

    Process {
        id: activeWindowProc
        command: ["hyprctl", "activewindow", "-j"]
        property var callback: null
        stdout: StdioCollector { id: activeWindowCollector }
        onExited: (code) => {
            if (code === 0 && activeWindowProc.callback) {
                try {
                    let win = JSON.parse(activeWindowCollector.text.trim())
                    activeWindowProc.callback(win)
                } catch(e) {
                    activeWindowProc.callback(null)
                }
            } else if (activeWindowProc.callback) {
                activeWindowProc.callback(null)
            }
        }
    }

    function getActiveHyprlandWindow(cb) {
        activeWindowProc.callback = cb
        activeWindowProc.running = true
    }

    Process {
        id: actionProc
        onExited: (code) => {
            actionProc.running = false
        }
    }

    Process {
        id: cleanActionProc
        onExited: (code) => {
            cleanActionProc.running = false
        }
    }

    Process {
        id: sendKeyProc
        onExited: (code) => {
            sendKeyProc.running = false
        }
    }

    Process {
        id: transcriptProc
        property string pendingSessionId: ""
        stdout: StdioCollector { id: transcriptCollector }
        onExited: (code) => {
            if (code === 0 && bridgeRoot.lastStoppedSession) {
                try {
                    let res = JSON.parse(transcriptCollector.text.trim())
                    let updated = Object.assign({}, bridgeRoot.lastStoppedSession)
                    updated.summary_preview = res.short_preview || "Tarea completada."
                    updated.full_markdown = res.full_markdown || ""
                    bridgeRoot.lastStoppedSession = updated
                } catch (e) {}
            }
        }
    }

    // Temporizador de 8s para el resumen de Stop (§6.5)
    Timer {
        id: stopTimer
        interval: 8000
        repeat: false
        onTriggered: {
            bridgeRoot.lastStoppedSession = null
        }
    }

    // Temporizador de gracia de 2.5s para mantener el micro-ticker visible tras completar paso (§13.1)
    Timer {
        id: tickerHoldTimer
        interval: 2500
        repeat: false
        onTriggered: {
            if (bridgeRoot.isAgentWorking && bridgeRoot.pendingRequests.length === 0) {
                bridgeRoot.isAgentWorking = false
            }
        }
    }

    // Temporizador para volver a idle si no hay actividad en 30s
    Timer {
        id: idleWatchdog
        interval: 30000
        repeat: false
        onTriggered: {
            bridgeRoot.isAgentWorking = false
        }
    }

    readonly property string socketPath: "/tmp/pom2.sock"

    Process {
        id: symlinkProc
        command: ["bash", "-c", "ln -sf /tmp/pom2.sock ${XDG_RUNTIME_DIR:-/run/user/1000}/pom2.sock 2>/dev/null || true"]
    }

    // Lector de sincronización redundante para telemetría desde /tmp/pom2-agent.json
    Process {
        id: syncAgentJsonProc
        command: ["cat", "/tmp/pom2-agent.json"]
        stdout: StdioCollector {
            id: syncAgentJsonCollector
            onTextChanged: {
                let raw = syncAgentJsonCollector.text.trim()
                if (!raw) return
                try {
                    let d = JSON.parse(raw)
                    if (d && (d.state === "working" || d.state === "waiting_input" || d.state === "waiting_permission" || d.active)) {
                        bridgeRoot.currentAgent = "antigravity"
                        bridgeRoot.isAgentWorking = true
                        if (d.surface) bridgeRoot.currentSurface = d.surface
                        if (d.tool && d.tool !== "inference") {
                            bridgeRoot.currentTool = d.tool
                        } else if (!bridgeRoot.currentTool) {
                            bridgeRoot.currentTool = d.tool || ""
                        }
                        if (d.target && d.tool !== "inference") {
                            bridgeRoot.currentTarget = d.target
                        } else if (!bridgeRoot.currentTarget) {
                            bridgeRoot.currentTarget = d.target || ""
                        }
                        if (Array.isArray(d.files_modified) && d.files_modified.length > 0) {
                            let merged = bridgeRoot.filesModified.slice()
                            d.files_modified.forEach(f => { if (!merged.includes(f)) merged.push(f) })
                            bridgeRoot.filesModified = merged
                        }
                        if (Array.isArray(d.history) && d.history.length > 0) {
                            bridgeRoot.recentHistory = d.history
                        }
                        if (d.file_path || d.old_string || d.new_string) {
                            let fp = d.file_path || bridgeRoot.currentTarget || ""
                            let lang = fp.includes(".") ? fp.split(".").pop().toUpperCase() : "CODE"
                            let l1 = d.new_string ? d.new_string.split("\n")[0] : ""
                            let l2 = (d.new_string && d.new_string.split("\n").length > 1) ? d.new_string.split("\n")[1] : ""
                            bridgeRoot.liveCodeSnippet = {
                                file_path: fp,
                                lang: lang,
                                line_start: 1,
                                lines: [l1, l2],
                                new_string: d.new_string || "",
                                old_string: d.old_string || ""
                            }
                            bridgeRoot.lastEvent = {
                                type: "PreToolUse",
                                payload: {
                                    file_path: fp,
                                    diff: d.diff || "",
                                    diff_additions: d.diff_additions || 0,
                                    diff_deletions: d.diff_deletions || 0
                                }
                            }
                        }
                        let hasQ = bridgeRoot.pendingRequests.some(r => r.eventType === "AskUserQuestion" || r.toolName === "AskUserQuestion")
                        let qId = d.question_id || ("q_" + (d.call_count || 0))
                        let isHandledQ = bridgeRoot.handledRequestIds.includes(qId)

                        if (d.active && d.state === "waiting_input" && Array.isArray(d.questions) && d.questions.length > 0 && !isHandledQ) {
                            if (!hasQ) {
                                let qReq = {
                                    requestId: qId,
                                    sessionId: "",
                                    agentId: "antigravity",
                                    projectName: bridgeRoot.currentProject,
                                    cwd: "",
                                    terminalPid: 0,
                                    eventType: "AskUserQuestion",
                                    toolName: "AskUserQuestion",
                                    command: "Cuestionario interactivo",
                                    filePath: "",
                                    syntheticDiff: "",
                                    diffAdditions: 0,
                                    diffDeletions: 0,
                                    isNewFile: false,
                                    risk: { level: "Safe", isHighRisk: false, lines: [] },
                                    questions: d.questions,
                                    stepCurrent: 1,
                                    stepTotal: 1,
                                    timestamp: Math.floor(Date.now() / 1000),
                                    socket: null
                                }
                                let pList = bridgeRoot.pendingRequests.slice()
                                pList.push(qReq)
                                bridgeRoot.pendingRequests = pList
                            }
                        } else if (hasQ && (isHandledQ || !d.active || d.state !== "waiting_input" || !d.questions || d.questions.length === 0)) {
                            bridgeRoot.pendingRequests = bridgeRoot.pendingRequests.filter(r => r.eventType !== "AskUserQuestion" && r.toolName !== "AskUserQuestion")
                        }

                        let hasP = bridgeRoot.pendingRequests.some(r => r.eventType === "PermissionRequest")
                        let permId = "perm_" + (d.call_count || 0) + "_" + (d.detail || d.target || "")
                        let isHandledPerm = bridgeRoot.handledRequestIds.includes(permId)

                        if (d.state === "waiting_permission" && !isHandledPerm) {
                            if (!hasP) {
                                let pReq = {
                                    requestId: permId,
                                    sessionId: "",
                                    agentId: "antigravity",
                                    projectName: bridgeRoot.currentProject,
                                    cwd: "",
                                    terminalPid: 0,
                                    eventType: "PermissionRequest",
                                    toolName: d.tool || "Bash",
                                    command: d.detail || d.target || "",
                                    filePath: d.file_path || "",
                                    syntheticDiff: d.diff || "",
                                    diffAdditions: d.diff_additions || 0,
                                    diffDeletions: d.diff_deletions || 0,
                                    isNewFile: false,
                                    risk: bridgeRoot.analyzeBashRisk(d.detail || d.target || ""),
                                    questions: [],
                                    stepCurrent: 1,
                                    stepTotal: 1,
                                    timestamp: Math.floor(Date.now() / 1000),
                                    socket: null
                                }
                                let pList = bridgeRoot.pendingRequests.slice()
                                pList.push(pReq)
                                bridgeRoot.pendingRequests = pList
                            }
                        } else if (hasP && (isHandledPerm || d.state !== "waiting_permission")) {
                            bridgeRoot.pendingRequests = bridgeRoot.pendingRequests.filter(r => r.eventType !== "PermissionRequest")
                        }
                    } else if (d && (d.state === "idle" || d.state === "finished" || !d.active) && bridgeRoot.currentAgent === "antigravity") {
                        bridgeRoot.isAgentWorking = false
                        bridgeRoot.currentTool = ""
                        bridgeRoot.currentTarget = ""
                        bridgeRoot.pendingRequests = []
                    }
                } catch(e) {}
            }
        }
    }

    Timer {
        id: agentJsonSyncTimer
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            if (!syncAgentJsonProc.running) syncAgentJsonProc.running = true
        }
    }

    function forceQuestionSync() {
        if (!syncAgentJsonProc.running) syncAgentJsonProc.running = true
    }

    Component.onCompleted: {
        server.active = true
        symlinkProc.running = true
        syncAgentJsonProc.running = true
    }

    // =========================================================================
    // ANALIZADOR DE RIESGO DE COMANDOS BASH (§10.2)
    // =========================================================================
    function analyzeBashRisk(cmd) {
        if (!cmd) return { level: "Safe", isHighRisk: false, lines: [] }
        let trimmed = String(cmd).trim()

        // Separar comandos encadenados multilínea (&&, ||, ;, \n)
        let rawLines = trimmed.split(/\s*&&\s*|\s*\|\|\s*|\s*;\s*|\n+/).filter(l => l.length > 0)

        let isDestructive = /(^|\s)(rm\s+(-[a-zA-Z]*r[a-zA-Z]*f|--recursive\s+--force)|sudo|dd\s+|chmod\s+(-R\s+)?777|mkfs|>\s*\/dev\/|git\s+push\s+.*--force|git\s+reset\s+--hard)(\s|$)/.test(cmd)
        let isModerate = /(^|\s)(npm\s+i|cargo\s+build|git\s+commit|mkdir|touch|mv|cp)(\s|$)/.test(cmd)

        let lvl = isDestructive ? "Destructive" : (isModerate ? "Moderate" : "Safe")
        return {
            level: lvl,
            isHighRisk: isDestructive,
            lines: rawLines.length > 0 ? rawLines : [trimmed]
        }
    }

    // =========================================================================
    // MOTOR DE DIFFS SINTÉTICOS EN MEMORIA (§10.1)
    // =========================================================================
    function generateSyntheticDiff(toolName, payload) {
        if (!payload) return { text: "", additions: 0, deletions: 0, isNew: false }

        let oldStr = payload.old_string || payload.old_str || ""
        let newStr = payload.new_string || payload.new_str || payload.content || ""
        let filePath = payload.file_path || payload.path || ""

        if (toolName === "Write" || (!oldStr && newStr)) {
            let lines = newStr.split("\n")
            let diffLines = lines.map(l => "+ " + l).join("\n")
            return {
                text: "--- /dev/null\n+++ " + filePath + "\n@@ -0,0 +1," + lines.length + " @@ [NEW FILE]\n" + diffLines,
                additions: lines.length,
                deletions: 0,
                isNew: true
            }
        }

        if (oldStr || newStr) {
            let oldLines = oldStr ? oldStr.split("\n") : []
            let newLines = newStr ? newStr.split("\n") : []
            let hunks = "--- a/" + filePath + "\n+++ b/" + filePath + "\n@@ -1," + oldLines.length + " +1," + newLines.length + " @@\n"
            for (let l of oldLines) hunks += "- " + l + "\n"
            for (let l of newLines) hunks += "+ " + l + "\n"
            return {
                text: hunks,
                additions: newLines.length,
                deletions: oldLines.length,
                isNew: false
            }
        }

        return { text: payload.diff || "", additions: payload.diff_additions || 0, deletions: payload.diff_deletions || 0, isNew: false }
    }

    SocketServer {
        id: server
        active: true
        path: bridgeRoot.socketPath

        handler: Component {
            Socket {
                id: clientSocket

                property string assignedRequestId: ""

                parser: SplitParser {
                    splitMarker: "\n"
                    onRead: (line) => {
                        line = line.trim()
                        if (!line) return
                        try {
                            let msg = JSON.parse(line)
                            bridgeRoot.handleMessage(msg, clientSocket)
                        } catch (e) {
                            clientSocket.write("ERROR: invalid_json\n")
                            clientSocket.flush()
                        }
                    }
                }

                onConnectionStateChanged: {
                    if (!connected && assignedRequestId !== "") {
                        let req = bridgeRoot.pendingRequests.find(r => r.requestId === assignedRequestId)
                        if (req && (req.eventType === "AskUserQuestion" || req.toolName === "AskUserQuestion" || req.eventType === "PermissionRequest")) {
                            return
                        }
                        bridgeRoot.removePendingRequest(assignedRequestId)
                    }
                }
            }
        }
    }

    function handleMessage(msg, socket) {
        bridgeRoot.lastEvent = msg
        let eventType = msg.event_type || ""
        let isBlocking = !!msg.blocking
        let reqId = msg.request_id || ("req_" + Math.random().toString(36).substring(2, 9))
        let payload = msg.payload || {}

        // Actualizar telemetría activa
        bridgeRoot.currentAgent = msg.agent_id || "agent"
        bridgeRoot.currentProject = msg.project_name || (msg.cwd ? msg.cwd.split("/").pop() : "")
        if (msg.surface || (payload && payload.surface)) {
            bridgeRoot.currentSurface = msg.surface || payload.surface
        }
        let incomingTool = payload.tool_name || msg.tool || ""
        let incomingTarget = payload.command || payload.file_path || payload.path || ""

        if (eventType === "PreInvocation") {
            if (!bridgeRoot.currentTool || bridgeRoot.currentTool === "idle" || bridgeRoot.currentTool === "Inference" || bridgeRoot.currentTool === "inference") {
                bridgeRoot.currentTool = incomingTool || "Inference"
                bridgeRoot.currentTarget = incomingTarget || "Pensando..."
            }
        } else {
            if (incomingTool) bridgeRoot.currentTool = incomingTool
            if (incomingTarget) bridgeRoot.currentTarget = incomingTarget
        }
        bridgeRoot.currentStep = payload.step_current || 0
        bridgeRoot.totalSteps = payload.step_total || 0

        // Registrar archivos modificados únicos
        let fpath = payload.file_path || payload.path || ""
        if (fpath && !bridgeRoot.filesModified.includes(fpath)) {
            let mods = bridgeRoot.filesModified.slice()
            mods.push(fpath)
            bridgeRoot.filesModified = mods
        }

        if (eventType === "PreToolUse" || eventType === "working") {
            bridgeRoot.isAgentWorking = true
            idleWatchdog.restart()
        } else if (eventType === "Stop") {
            bridgeRoot.isAgentWorking = false
            bridgeRoot.currentTool = ""
            bridgeRoot.currentTarget = ""
            bridgeRoot.pendingRequests = []
            let stoppedObj = Object.assign({}, msg)
            stoppedObj.summary_preview = "Tarea completada."
            stoppedObj.full_markdown = ""
            bridgeRoot.lastStoppedSession = stoppedObj
            stopTimer.restart()

            // Extracción de resumen de transcript (§9.1)
            let tPath = msg.transcript_path || (payload && payload.transcript_path) || ""
            if (tPath) {
                transcriptProc.pendingSessionId = msg.session_id || ""
                transcriptProc.command = ["/home/emn/.config/quickshell/scripts/pom2-transcript-tail.py", tPath]
                transcriptProc.running = true
            }
        }

        // Actualizar pipeline de pasos (§13.2)
        let tName = bridgeRoot.currentTool || payload.tool_name || msg.tool_name || ""
        if (tName) {
            let pipe = bridgeRoot.stepPipeline.slice()
            if (eventType === "PreToolUse" || eventType === "PermissionRequest") {
                pipe = pipe.map(s => s.status === "running" ? { name: s.name, status: "completed" } : s)
                pipe.push({ name: tName, status: "running" })
                if (pipe.length > 4) pipe.shift()
                bridgeRoot.stepPipeline = pipe
            } else if (eventType === "PostToolUse") {
                pipe = pipe.map((s, idx) => (idx === pipe.length - 1) ? { name: s.name, status: "completed" } : s)
                bridgeRoot.stepPipeline = pipe
                tickerHoldTimer.restart()

                // Si había una petición de permiso o cuestionario pendiente, ya fue resuelta en el IDE
                if (bridgeRoot.pendingRequests.length > 0) {
                    let remaining = bridgeRoot.pendingRequests.filter(r => {
                        let isThisTool = (r.toolName === tName || (tName === "Bash" && r.toolName.toLowerCase().includes("bash")) || (tName.toLowerCase().includes("ask") && r.eventType === "AskUserQuestion"))
                        return !isThisTool
                    })
                    bridgeRoot.pendingRequests = remaining
                }
            }
        }

        // Actualizar liveCodeSnippet (§13.1 & §13.2)
        if (msg.code_snippet) {
            bridgeRoot.liveCodeSnippet = msg.code_snippet
        } else if (fpath) {
            let lang = fpath.includes(".") ? fpath.split(".").pop().toUpperCase() : "CODE"
            let l1 = payload.new_string ? payload.new_string.split("\n")[0] : ""
            let l2 = payload.new_string && payload.new_string.split("\n").length > 1 ? payload.new_string.split("\n")[1] : ""
            bridgeRoot.liveCodeSnippet = {
                file_path: fpath,
                lang: lang,
                line_start: 1,
                lines: [l1, l2],
                new_string: payload.new_string || payload.content || "",
                old_string: payload.old_string || ""
            }
        }

        // Actualizar liveBashOutput (§13.2)
        let tToolLower = (bridgeRoot.currentTool || "").toLowerCase()
        if (payload.command || tToolLower.includes("bash") || tToolLower.includes("run") || tToolLower.includes("command")) {
            let rawCmd = String(payload.command || bridgeRoot.currentTarget).trim()
            let stdout = String(payload.stdout || payload.output || "")
            let lastLine = stdout ? stdout.trim().split("\n").pop() : ""
            let isPassed = lastLine.includes("PASSED") || lastLine.includes("✓") || lastLine.includes("SUCCESS") || lastLine.includes("OK") || (eventType === "PostToolUse" && payload.status === "ok")
            let isFailed = lastLine.includes("FAILED") || lastLine.includes("ERROR") || lastLine.includes("ERR") || lastLine.includes("FAIL") || (eventType === "PostToolUse" && payload.status === "error")
            let fallbackMsg = isFailed ? "✗ Falló ejecución de comando" : (isPassed ? "✓ Comando completado" : "Ejecutando comando en terminal...")
            bridgeRoot.liveBashOutput = {
                command: rawCmd,
                lastLine: lastLine || fallbackMsg,
                isPassed: isPassed,
                isFailed: isFailed
            }
        }

        // Calcular diff sintético (§10.1)
        let synDiff = bridgeRoot.generateSyntheticDiff(bridgeRoot.currentTool, payload)

        // Registrar en historial reciente
        if (bridgeRoot.currentTool || payload.command || fpath) {
            let hist = bridgeRoot.recentHistory.slice()
            hist.unshift({
                time: Qt.formatTime(new Date(), "hh:mm:ss"),
                agent: bridgeRoot.currentAgent,
                tool: bridgeRoot.currentTool || "Tool",
                target: bridgeRoot.currentTarget,
                event: eventType,
                diffAdd: synDiff.additions || payload.diff_additions || 0,
                diffDel: synDiff.deletions || payload.diff_deletions || 0,
                status: eventType === "error" ? "error" : (eventType === "Stop" ? "ok" : "ok")
            })
            if (hist.length > 25) hist.pop()
            bridgeRoot.recentHistory = hist
        }

        // =====================================================================
        // MATRIZ DE DECISIONES Y REGLAS "ALWAYS" EN MEMORIA (§9.2)
        // =====================================================================
        if (isBlocking || eventType === "PermissionRequest" || eventType === "AskUserQuestion") {
            // Verificar si existe regla en memoria para auto-aprobar (<1ms §9.2)
            let cmdPrefix = payload.command ? String(payload.command).trim().split(" ")[0] : ""
            let ruleMatch = bridgeRoot.sessionRules.find(r => {
                let matchTool = (r.toolName === bridgeRoot.currentTool)
                let matchSess = (!r.sessionId || r.sessionId === msg.session_id)
                let matchCmd = (!r.commandPrefix || (cmdPrefix && cmdPrefix === r.commandPrefix))
                return matchTool && matchSess && matchCmd
            })

            if (ruleMatch && eventType !== "AskUserQuestion") {
                try {
                    let autoResp = {
                        decision: "allow",
                        remember_for_session: true,
                        reason: "Auto-approved by Always rule in POM-2 island"
                    }
                    socket.write(JSON.stringify(autoResp) + "\n")
                    socket.flush()
                    socket.connected = false
                    return
                } catch (e) {}
            }

            // Análisis de riesgo de comandos (§10.2)
            let riskAnalysis = bridgeRoot.analyzeBashRisk(payload.command || "")

            // Extraer preguntas para AskUserQuestion (§9.3)
            let questionsList = payload.questions || (payload.tool_input && payload.tool_input.questions) || []

            socket.assignedRequestId = reqId
            let req = {
                requestId: reqId,
                sessionId: msg.session_id || "",
                agentId: bridgeRoot.currentAgent,
                projectName: bridgeRoot.currentProject,
                cwd: msg.cwd || "",
                terminalPid: msg.terminal_pid || 0,
                eventType: eventType,
                toolName: bridgeRoot.currentTool || "Bash",
                command: payload.command || "",
                filePath: fpath,
                syntheticDiff: synDiff.text,
                diffAdditions: synDiff.additions,
                diffDeletions: synDiff.deletions,
                isNewFile: synDiff.isNew,
                risk: riskAnalysis,
                questions: questionsList,
                stepCurrent: payload.step_current || 1,
                stepTotal: payload.step_total || 1,
                timestamp: msg.timestamp || Math.floor(Date.now() / 1000),
                socket: socket
            }
            let list = bridgeRoot.pendingRequests.slice()
            list.push(req)
            bridgeRoot.pendingRequests = list
        } else {
            // No bloqueante: responder OK de inmediato
            try {
                socket.write("OK\n")
                socket.flush()
                socket.connected = false
            } catch (e) {}
        }
    }

    function removePendingRequest(reqId) {
        let list = bridgeRoot.pendingRequests.filter(r => r.requestId !== reqId)
        bridgeRoot.pendingRequests = list
    }

    function respond(reqId, decision, rememberForSession, reason, updatedInput) {
        let req = bridgeRoot.pendingRequests.find(r => r.requestId === reqId)
        if (!req) return false

        let respObj = {
            decision: decision || "allow",
            remember_for_session: !!rememberForSession,
            updated_input: updatedInput || null,
            reason: reason || "Decision from POM-2 island"
        }

        try {
            if (req.socket && req.socket.connected) {
                req.socket.write(JSON.stringify(respObj) + "\n")
                req.socket.flush()
                req.socket.connected = false
            }
        } catch (e) {
            console.warn("[AgentBridge] Error responding to socket:", e)
        }

        removePendingRequest(reqId)
        return true
    }

    // [ Allow ] (§9.2)
    function allow(reqId) {
        let targetId = reqId || (currentRequest ? currentRequest.requestId : "")
        if (targetId) {
            let handled = bridgeRoot.handledRequestIds.slice()
            if (!handled.includes(targetId)) handled.push(targetId)
            bridgeRoot.handledRequestIds = handled

            let req = bridgeRoot.pendingRequests.find(r => r.requestId === targetId)
            if (req && req.socket && req.socket.connected) {
                try {
                    req.socket.write(JSON.stringify({ decision: "allow", reason: "Allowed from POM-2 island" }) + "\n")
                    req.socket.flush()
                    req.socket.connected = false
                } catch(e) {}
            }

            removePendingRequest(targetId)
            Fsm.cancelHover()

            if (!cleanActionProc.running) {
                cleanActionProc.command = [
                    "bash", "-c",
                    "python3 -c 'import json, os; p=\"/tmp/pom2-decision.json\"; json.dump({\"decision\": \"allow\", \"reason\": \"Allowed from POM-2 island\"}, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)' ; " +
                    "python3 -c 'import json, os; p=\"/tmp/pom2-agent.json\"; d=json.load(open(p)) if os.path.exists(p) else {}; d[\"state\"]=\"working\"; d[\"tool\"]=\"run_command\"; json.dump(d, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)'"
                ]
                cleanActionProc.running = true
            }
            return true
        }
        return false
    }

    // [ Always ] (§9.2: almacena regla en memoria para auto-aprobar llamadas idénticas)
    function always(reqId) {
        let targetId = reqId || (currentRequest ? currentRequest.requestId : "")
        let req = bridgeRoot.pendingRequests.find(r => r.requestId === targetId)
        if (req) {
            let cmdPrefix = req.command ? String(req.command).trim().split(" ")[0] : ""
            let rules = bridgeRoot.sessionRules.slice()
            rules.push({
                sessionId: req.sessionId,
                toolName: req.toolName,
                commandPrefix: cmdPrefix
            })
            bridgeRoot.sessionRules = rules
        }
        if (targetId) {
            let handled = bridgeRoot.handledRequestIds.slice()
            if (!handled.includes(targetId)) handled.push(targetId)
            bridgeRoot.handledRequestIds = handled

            if (req && req.socket && req.socket.connected) {
                try {
                    req.socket.write(JSON.stringify({ decision: "allow", remember_for_session: true, reason: "Always allowed from POM-2 island" }) + "\n")
                    req.socket.flush()
                    req.socket.connected = false
                } catch(e) {}
            }

            removePendingRequest(targetId)
            Fsm.cancelHover()

            if (!cleanActionProc.running) {
                cleanActionProc.command = [
                    "bash", "-c",
                    "python3 -c 'import json, os; p=\"/tmp/pom2-decision.json\"; json.dump({\"decision\": \"allow\", \"reason\": \"Always allowed from POM-2 island\"}, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)' ; " +
                    "python3 -c 'import json, os; p=\"/tmp/pom2-agent.json\"; d=json.load(open(p)) if os.path.exists(p) else {}; d[\"state\"]=\"working\"; d[\"tool\"]=\"run_command\"; json.dump(d, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)'"
                ]
                cleanActionProc.running = true
            }
            return true
        }
        return false
    }

    // [ Deny ] (§9.2)
    function deny(reqId, reasonText) {
        let targetId = reqId || (currentRequest ? currentRequest.requestId : "")
        let r = reasonText || "Rejected by user from POM-2 island"
        if (targetId) {
            let handled = bridgeRoot.handledRequestIds.slice()
            if (!handled.includes(targetId)) handled.push(targetId)
            bridgeRoot.handledRequestIds = handled

            let req = bridgeRoot.pendingRequests.find(r => r.requestId === targetId)
            if (req && req.socket && req.socket.connected) {
                try {
                    req.socket.write(JSON.stringify({ decision: "deny", reason: r }) + "\n")
                    req.socket.flush()
                    req.socket.connected = false
                } catch(e) {}
            }

            removePendingRequest(targetId)
            Fsm.cancelHover()

            if (!cleanActionProc.running) {
                cleanActionProc.command = [
                    "bash", "-c",
                    "python3 -c 'import json, os; p=\"/tmp/pom2-decision.json\"; json.dump({\"decision\": \"deny\", \"reason\": \"Denegado desde la Isla POM-2\"}, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)' ; " +
                    "python3 -c 'import json, os; p=\"/tmp/pom2-agent.json\"; d=json.load(open(p)) if os.path.exists(p) else {}; d[\"state\"]=\"idle\"; d[\"active\"]=False; json.dump(d, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)'"
                ]
                cleanActionProc.running = true
            }
            return true
        }
        return false
    }

    // [ Terminal ] (§9.2: fallback limpio con foco a terminal)
    function terminal(reqId) {
        let targetId = reqId || (currentRequest ? currentRequest.requestId : "")
        let req = bridgeRoot.pendingRequests.find(r => r.requestId === targetId)

        if (targetId) {
            let handled = bridgeRoot.handledRequestIds.slice()
            if (!handled.includes(targetId)) handled.push(targetId)
            bridgeRoot.handledRequestIds = handled

            if (req && req.socket && req.socket.connected) {
                try {
                    req.socket.write(JSON.stringify({ decision: "ask", reason: "Redirected to terminal by user" }) + "\n")
                    req.socket.flush()
                    req.socket.connected = false
                } catch(e) {}
            }

            removePendingRequest(targetId)
            Fsm.cancelHover()
        }

        let isCli = (bridgeRoot.currentSurface === "cli")
        let focusTarget = isCli ? "--surface cli" : "--surface ide"
        if (!cleanActionProc.running) {
            cleanActionProc.command = [
                "bash", "-c",
                "python3 -c 'import json, os; p=\"/tmp/pom2-decision.json\"; json.dump({\"decision\": \"ask\", \"reason\": \"Redirigido a terminal/IDE\"}, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)' ; " +
                "python3 -c 'import json, os; p=\"/tmp/pom2-agent.json\"; d=json.load(open(p)) if os.path.exists(p) else {}; d[\"tool\"]=\"idle\"; d[\"questions\"]=[]; d[\"state\"]=\"idle\"; d[\"active\"]=False; json.dump(d, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)' ; " +
                "python3 /home/emn/.config/quickshell/scripts/pom2-sendkey.py --focus-only " + focusTarget
            ]
            cleanActionProc.running = true
        }
        return true
    }

    // [ Submit Cuestionario ] (§9.3: inyección de respuesta updatedInput)
    function answerQuestion(reqId, answers, optionNumber) {
        let targetId = reqId || (currentQuestion ? currentQuestion.requestId : "")
        if (targetId) {
            let handled = bridgeRoot.handledRequestIds.slice()
            if (!handled.includes(targetId)) handled.push(targetId)
            bridgeRoot.handledRequestIds = handled

            let req = bridgeRoot.pendingRequests.find(r => r.requestId === targetId)
            if (req && req.socket && req.socket.connected) {
                try {
                    req.socket.write(JSON.stringify({ decision: "allow", updated_input: answers }) + "\n")
                    req.socket.flush()
                    req.socket.connected = false
                } catch(e) {}
            }

            removePendingRequest(targetId)
            Fsm.cancelHover()

            let ansStr = Array.isArray(answers) ? answers.join(", ") : String(answers || "")
            let safeAns = ansStr.replace(/'/g, "'\\''")
            let optNum = optionNumber || 1
            let isIde = (bridgeRoot.currentSurface === "ide")
            let sendkeyCmd = isIde ? "python3 /home/emn/.config/quickshell/scripts/pom2-sendkey.py --focus-only --surface ide --clipboard '" + safeAns + "'"
                                   : "python3 /home/emn/.config/quickshell/scripts/pom2-sendkey.py --surface cli --option " + String(optNum) + " --clipboard '" + safeAns + "'"

            if (!cleanActionProc.running) {
                cleanActionProc.command = [
                    "bash", "-c",
                    "python3 -c 'import json, os; p=\"/tmp/pom2-agent.json\"; d=json.load(open(p)) if os.path.exists(p) else {}; d[\"tool\"]=\"idle\"; d[\"questions\"]=[]; d[\"state\"]=\"working\"; d[\"active\"]=True; json.dump(d, open(p+\".tmp\",\"w\")); os.replace(p+\".tmp\", p)' ; " +
                    sendkeyCmd
                ]
                cleanActionProc.running = true
            }
            return true
        }
        return false
    }

    function dismissQuestion(reqId) {
        let targetId = reqId || (currentQuestion ? currentQuestion.requestId : "")
        if (targetId) {
            let handled = bridgeRoot.handledRequestIds.slice()
            if (!handled.includes(targetId)) handled.push(targetId)
            bridgeRoot.handledRequestIds = handled
            removePendingRequest(targetId)
            Fsm.cancelHover()
            return true
        }
        return false
    }

    function rotateRequest(index) {
        if (index > 0 && index < pendingRequests.length) {
            let copy = pendingRequests.slice()
            let item = copy.splice(index, 1)[0]
            copy.unshift(item)
            pendingRequests = copy
        }
    }

    function dismissSummary() {
        bridgeRoot.lastStoppedSession = null
        stopTimer.stop()
    }

    function clearHistory() {
        bridgeRoot.recentHistory = []
    }
}
