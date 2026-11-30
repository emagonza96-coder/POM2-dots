pragma Singleton
import Quickshell
import QtQuick

Singleton {
    // Colores POM-2 (tokens canónicos de POM2_Isla_Spec_v2)
    readonly property color bg: "#08100a"
    readonly property color surface: "#0e180f"
    readonly property color surfaceSubtle: "#0a140b"
    readonly property color surfaceDark: "#050b06"
    readonly property color separator: "#1e2e1f"
    readonly property color border: "#4e9e5a"
    readonly property color accent: "#6abf74"
    readonly property color text: "#b8d4bc"
    readonly property color muted: "#5a7a5e"
    readonly property color amber: "#c8a86a"
    readonly property color danger: "#b85c5c"

    // Alias de retrocompatibilidad
    readonly property color red: danger

    // Tipografía
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "POM2Icons"
    readonly property real fontPointSize: 11.0
    readonly property real fontLineHeight: 1.35

    // Tamaños en px heredados
    readonly property int fontSizeSm: 9
    readonly property int fontSize: 10
    readonly property int fontSizeLg: 12
}
