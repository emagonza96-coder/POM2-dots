pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Io

Singleton {
    id: notifsRoot

    // ==========================================
    // ESTADO PÚBLICO
    // ==========================================
    property int unreadCount: 0
    property bool dnd: false
    property var history: []
    property var activePopup: null
    property var popupQueue: []

    signal popupTriggered(var notif)
    signal popupClosed()

    // Servidor DBus integrado de Quickshell
    NotificationServer {
        id: server
        actionsSupported: true
        imageSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        keepOnReload: true
    }

    Connections {
        target: server
        function onNotification(notif) {
            notifsRoot.handleIncoming(notif)
        }
    }

    function toggleDnd() {
        dnd = !dnd
        saveState()
    }

    function handleIncoming(notif) {
        if (!notif) return

        // Mantener viva la notificación en Quickshell
        notif.tracked = true

        let item = {
            id: notif.id,
            appName: notif.appName || "Sistema",
            appIcon: notif.appIcon || "",
            summary: notif.summary || "",
            body: notif.body || "",
            urgency: notif.urgency, // NotificationUrgency.Low, Normal, Critical
            timestamp: Date.now(),
            ref: notif
        }

        // Agregar al historial (al inicio)
        let hist = notifsRoot.history.slice(0)
        hist.unshift(item)
        if (hist.length > 50) hist = hist.slice(0, 50)
        notifsRoot.history = hist

        notifsRoot.unreadCount++
        saveState()

        let appLower = (item.appName || "").toLowerCase()
        let sumLower = (item.summary || "").toLowerCase()
        let bodyLower = (item.body || "").toLowerCase()
        let isAgyQuestion = appLower.includes("antigravity") && (sumLower.includes("question") || sumLower.includes("pregunta") || bodyLower.includes("question") || bodyLower.includes("pregunta"))
        if (isAgyQuestion) {
            AgentBridge.forceQuestionSync()
            return
        }

        // Si DND está activo o es Low, no mostrar popup flotante
        if (notifsRoot.dnd || notif.urgency === NotificationUrgency.Low) {
            return
        }

        // Si ya hay un popup activo, encolar
        if (notifsRoot.activePopup !== null) {
            let q = notifsRoot.popupQueue.slice(0)
            q.push(item)
            notifsRoot.popupQueue = q
        } else {
            showPopup(item)
        }
    }

    function showPopup(item) {
        notifsRoot.activePopup = item
        notifsRoot.popupTriggered(item)

        // Temporizador de cierre según urgencia (§5 spec: Normal -> 6s, Critical -> manual)
        if (item.urgency === NotificationUrgency.Critical) {
            popupTimer.stop()
        } else {
            popupTimer.interval = 6000
            popupTimer.restart()
        }
    }

    function nextPopup() {
        if (notifsRoot.popupQueue.length > 0) {
            let q = notifsRoot.popupQueue.slice(0)
            let next = q.shift()
            notifsRoot.popupQueue = q
            showPopup(next)
        } else {
            notifsRoot.activePopup = null
            notifsRoot.popupClosed()
        }
    }

    Process {
        id: notifProc
    }

    function focusApp(appName) {
        let app = (appName || "").toLowerCase().trim()
        let target = ""
        if (app.includes("antigravity")) {
            target = "class:^(antigravity-ide)$"
        } else if (app.includes("kitty")) {
            target = "class:^(kitty)$"
        } else if (app.length > 0) {
            let escaped = app.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")
            target = "class:^(" + escaped + ")$"
        }
        if (target !== "") {
            notifProc.running = false
            notifProc.command = ["hyprctl", "dispatch", "focuswindow", target]
            notifProc.running = true
        }
    }

    function activateActivePopup() {
        if (!activePopup) return
        popupTimer.stop()
        let ref = activePopup.ref
        if (ref && ref.actions) {
            for (let i = 0; i < ref.actions.length; i++) {
                let a = ref.actions[i]
                if (a && a.identifier === "default") {
                    try { a.invoke() } catch(e) {}
                    break
                }
            }
        }
        focusApp(activePopup.appName)
        nextPopup()
    }

    function invokeNotificationAction(actionId) {
        if (!activePopup) return
        popupTimer.stop()
        let ref = activePopup.ref
        if (ref && ref.actions) {
            for (let i = 0; i < ref.actions.length; i++) {
                let a = ref.actions[i]
                if (a && a.identifier === actionId) {
                    try { a.invoke() } catch(e) {}
                    break
                }
            }
        }
        focusApp(activePopup.appName)
        nextPopup()
    }

    function dismissActivePopup() {
        popupTimer.stop()
        if (notifsRoot.activePopup && notifsRoot.activePopup.ref) {
            try { notifsRoot.activePopup.ref.dismiss() } catch(e) {}
        }
        nextPopup()
    }

    function pausePopupTimer() {
        popupTimer.stop()
    }

    function resumePopupTimer() {
        if (notifsRoot.activePopup && notifsRoot.activePopup.urgency !== NotificationUrgency.Critical) {
            popupTimer.restart()
        }
    }

    function clearAll() {
        popupTimer.stop()
        notifsRoot.popupQueue = []
        notifsRoot.activePopup = null

        // Descartar todas las notificaciones activas
        for (let i = 0; i < notifsRoot.history.length; i++) {
            let item = notifsRoot.history[i]
            if (item && item.ref) {
                try { item.ref.dismiss() } catch(e) {}
            }
        }
        notifsRoot.history = []
        notifsRoot.unreadCount = 0
        notifsRoot.popupClosed()
        saveState()
    }

    function markAllAsRead() {
        notifsRoot.unreadCount = 0
        saveState()
    }

    Timer {
        id: popupTimer
        repeat: false
        onTriggered: {
            notifsRoot.nextPopup()
        }
    }

    // Persistencia del historial en disco
    readonly property string stateFilePath: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/pom2/notifs.json"

    Process {
        id: saveProc
    }

    Timer {
        id: saveDebounceTimer
        interval: 300
        repeat: false
        onTriggered: notifsRoot.flushState()
    }

    function saveState() {
        saveDebounceTimer.restart()
    }

    function flushState() {
        let serializable = {
            unreadCount: notifsRoot.unreadCount,
            dnd: notifsRoot.dnd,
            history: notifsRoot.history.map(item => ({
                id: item.id,
                appName: item.appName,
                appIcon: item.appIcon,
                summary: item.summary,
                body: item.body,
                urgency: item.urgency,
                timestamp: item.timestamp
            }))
        }
        try {
            let jsonStr = JSON.stringify(serializable)
            saveProc.running = false
            saveProc.command = [
                "python3", "-c",
                "import sys, os; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); tmp=p+'.tmp'; open(tmp, 'w').write(sys.argv[2]); os.replace(tmp, p)",
                notifsRoot.stateFilePath, jsonStr
            ]
            saveProc.running = true
        } catch(e) {
            console.warn("[Notifs] Save error:", e)
        }
    }

    Process {
        id: loadProc
        command: ["cat", notifsRoot.stateFilePath]
        stdout: StdioCollector { id: loadCollector }
        onExited: {
            try {
                let data = JSON.parse(loadCollector.text.trim())
                if (data) {
                    notifsRoot.unreadCount = data.unreadCount || 0
                    notifsRoot.dnd = !!data.dnd
                    if (Array.isArray(data.history)) {
                        notifsRoot.history = data.history
                    }
                }
            } catch(e) {}
        }
    }

    Component.onCompleted: {
        loadProc.running = true
    }
}
