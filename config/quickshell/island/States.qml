pragma Singleton
import QtQuick
import Quickshell
import ".."

Singleton {
    id: statesRoot

    function widthFor(stateName, activeTab, currentRequest, currentQuestion) {
        if (stateName === "DASHBOARD" || stateName === "EXPANDED_HUD" || stateName === "EXPANDED_SPLIT" || stateName === "EXPANDED_SPLIT_ACTIVITY" || stateName === "ACTIVITY") {
            switch (activeTab) {
                case "code":   return 760
                case "dash":   return 720
                case "perf":   return 700
                case "chat":   return 600
                case "pwr":    return 620
                case "media":  return 680
                case "notifs": return 680
                default:       return 720
            }
        }
        switch (stateName) {
            case "EXPANDED_PERMISSION":
            case "PERMISSION":              return 600
            case "EXPANDED_DIFF_PREVIEW":
            case "PERMISSION_DIFF":         return 580
            case "EXPANDED_QUESTION":
            case "QUESTION":                return 600
            case "EXPANDED_IDE_VIEW":       return 540
            case "COMPACT_CODE_TICKER":     return 420
            case "EXPANDED_DROP":           return 440
            case "EXPANDED_CHAT":           return 460
            case "SUMMARY_STOP":
            case "SUMMARY":                 return 540
            case "NOTIF_POPUP":             return 540
            case "COMPACT":
            default:                        return 340
        }
    }

    function heightFor(stateName, activeTab, currentRequest, currentQuestion) {
        if (stateName === "DASHBOARD" || stateName === "EXPANDED_HUD" || stateName === "EXPANDED_SPLIT" || stateName === "EXPANDED_SPLIT_ACTIVITY" || stateName === "ACTIVITY") {
            switch (activeTab) {
                case "code":   return 190
                case "notifs": return 160
                case "media":  return 158
                case "chat":   return 140
                case "perf":   return 120
                case "dash":   return 164
                case "pwr":    return 100
                default:       return 164
            }
        }
        switch (stateName) {
            case "EXPANDED_PERMISSION":
            case "PERMISSION": {
                let req = currentRequest || AgentBridge.currentRequest
                let cmd = req ? (req.command || req.filePath || "") : ""
                let lines = req && req.risk && req.risk.lines ? req.risk.lines.length : 1
                let len = cmd.length
                if (lines > 2 || len > 120) return 230
                if (lines > 1 || len > 60) return 205
                return 185
            }
            case "EXPANDED_DIFF_PREVIEW":
            case "PERMISSION_DIFF":         return 130
            case "EXPANDED_QUESTION":
            case "QUESTION": {
                let q = currentQuestion || AgentBridge.currentQuestion
                let qText = (q && q.questions && q.questions[0] && q.questions[0].question) ? q.questions[0].question : ""
                let opts = (q && q.questions && q.questions[0] && q.questions[0].options) ? q.questions[0].options.length : 3
                let baseH = (qText.length > 70) ? 185 : 165
                return Math.min(360, Math.max(240, baseH + opts * 32))
            }
            case "EXPANDED_IDE_VIEW":       return 130
            case "COMPACT_CODE_TICKER":     return 50
            case "EXPANDED_DROP":           return 66
            case "EXPANDED_CHAT":           return 88
            case "SUMMARY_STOP":
            case "SUMMARY":                 return 58
            case "NOTIF_POPUP": {
                let n = Notifs.activePopup
                let bodyLen = n ? (n.body ? n.body.length : (n.summary ? n.summary.length : 0)) : 0
                if (bodyLen > 70) return 66
                return 54
            }
            case "COMPACT":
            default:                        return 26
        }
    }

    function borderFor(stateName) {
        if (stateName === "EXPANDED_PERMISSION" || stateName === "PERMISSION" ||
            stateName === "EXPANDED_DIFF_PREVIEW" || stateName === "PERMISSION_DIFF" ||
            stateName === "EXPANDED_QUESTION" || stateName === "QUESTION") {
            return Theme.amber
        }
        if (stateName === "SUMMARY_STOP" || stateName === "SUMMARY" ||
            stateName === "EXPANDED_DROP" || stateName === "EXPANDED_IDE_VIEW") {
            return Theme.accent
        }
        if (stateName === "NOTIF_POPUP") {
            return (Notifs.activePopup && Notifs.activePopup.urgency === 2) ? Theme.amber : Theme.border
        }
        if (stateName === "DASHBOARD" || stateName === "EXPANDED_HUD" || stateName === "EXPANDED_SPLIT" ||
            stateName === "EXPANDED_SPLIT_ACTIVITY" || stateName === "ACTIVITY" ||
            stateName === "EXPANDED_CHAT" || stateName === "COMPACT_CODE_TICKER") {
            return Theme.border
        }
        return Theme.separator
    }

    function priorityFor(stateName) {
        switch (stateName) {
            case "EXPANDED_QUESTION":
            case "QUESTION":
            case "EXPANDED_PERMISSION":
            case "PERMISSION":              return 900
            case "NOTIF_POPUP":             return (Notifs.activePopup && Notifs.activePopup.urgency === 2) ? 800 : 400
            case "EXPANDED_HUD":
            case "DASHBOARD":
            case "EXPANDED_SPLIT":
            case "ACTIVITY":                return 500
            case "EXPANDED_IDE_VIEW":       return 450
            case "SUMMARY_STOP":
            case "SUMMARY":                 return 100
            default:                        return 0
        }
    }
}

