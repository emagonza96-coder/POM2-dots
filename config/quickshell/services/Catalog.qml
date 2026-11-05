pragma Singleton
import QtQuick

Item {
    id: catalogRoot

    readonly property var agents: [
        { id: "claude-code",  name: "Claude Code",  icon: "󰍛", hookCmd: "pom2-hook --agent claude" },
        { id: "gemini-cli",   name: "Gemini CLI",   icon: "󰈈", hookCmd: "pom2-hook --agent gemini" },
        { id: "antigravity",  name: "Antigravity",  icon: "󰍛", hookCmd: "pom2-hook --agent antigravity" },
        { id: "codex",        name: "Codex",        icon: "󰘦", hookCmd: "pom2-hook --agent codex" },
        { id: "opencode",     name: "OpenCode",     icon: "󰘦", hookCmd: "pom2-hook --agent opencode" }
    ]

    readonly property var pills: [
        { id: "media",   title: "Media",   source: "Mpris",    interval: 1000 },
        { id: "sistema", title: "Sistema", source: "SysStats", interval: 5000 },
        { id: "notifs",  title: "Notifs",  source: "Notifs",   interval: 0 },
        { id: "clima",   title: "Clima",   source: "wttr.in",  interval: 600000 }
    ]
}
