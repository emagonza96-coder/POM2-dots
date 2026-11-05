pragma Singleton
import QtQuick
import Quickshell
import ".."

Singleton {
    id: statesRoot

    function widthFor(stateName) {
        switch (stateName) {
            case "DASHBOARD":               return 500
            case "EXPANDED_SPLIT":
            case "EXPANDED_SPLIT_ACTIVITY":
            case "ACTIVITY":                return 560
            case "EXPANDED_PERMISSION":
            case "PERMISSION":              return 460
            case "EXPANDED_DIFF_PREVIEW":
            case "PERMISSION_DIFF":         return 540
            case "EXPANDED_QUESTION":
            case "QUESTION":                return 480
            case "EXPANDED_IDE_VIEW":       return 580
            case "COMPACT_CODE_TICKER":     return 380
            case "EXPANDED_DROP":           return 420
            case "EXPANDED_CHAT":           return 520
            case "SUMMARY_STOP":
            case "SUMMARY":                 return 460
            case "NOTIF_POPUP":             return 440
            case "COMPACT":
            default:                        return 0
        }
    }

    function heightFor(stateName) {
        switch (stateName) {
            case "DASHBOARD":               return 348
            case "EXPANDED_SPLIT":
            case "EXPANDED_SPLIT_ACTIVITY":
            case "ACTIVITY":                return 116
            case "EXPANDED_PERMISSION":
            case "PERMISSION":              return 104
            case "EXPANDED_DIFF_PREVIEW":
            case "PERMISSION_DIFF":         return 260
            case "EXPANDED_QUESTION":
            case "QUESTION":                return 168
            case "EXPANDED_IDE_VIEW":       return 250
            case "COMPACT_CODE_TICKER":     return 68
            case "EXPANDED_DROP":           return 130
            case "EXPANDED_CHAT":           return 240
            case "SUMMARY_STOP":
            case "SUMMARY":                 return 112
            case "NOTIF_POPUP":             return 98
            case "COMPACT":
            default:                        return 0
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
        if (stateName === "DASHBOARD" || stateName === "EXPANDED_SPLIT" ||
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
            case "EXPANDED_SPLIT":
            case "ACTIVITY":                return 500
            case "EXPANDED_IDE_VIEW":       return 450
            case "SUMMARY_STOP":
            case "SUMMARY":                 return 100
            default:                        return 0
        }
    }
}

