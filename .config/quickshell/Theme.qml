pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property var palettes: ({
        "tokyo-night": {
            name: "Tokyo Night",
            accent: "#7aa2f7", accentText: "#15161e",
            text: "#eef1fb", muted: "#8c95b8",
            surface: "#121318", hover: "#1e2029", border: "#2a2d3a",
            red: "#f7768e", green: "#9ece6a", yellow: "#e0af68"
        },
        "catppuccin-mocha": {
            name: "Catppuccin Mocha",
            accent: "#89b4fa", accentText: "#11111b",
            text: "#cdd6f4", muted: "#9399b2",
            surface: "#14141f", hover: "#232334", border: "#313244",
            red: "#f38ba8", green: "#a6e3a1", yellow: "#f9e2af"
        },
        "catppuccin-latte": {
            name: "Catppuccin Latte",
            accent: "#1e66f5", accentText: "#eff1f5",
            text: "#4c4f69", muted: "#6c6f85",
            surface: "#eff1f5", hover: "#dce0e8", border: "#bcc0cc",
            red: "#d20f39", green: "#40a02b", yellow: "#df8e1d"
        },
        "rose-pine": {
            name: "Rose Pine",
            accent: "#ebbcba", accentText: "#191724",
            text: "#e0def4", muted: "#908caa",
            surface: "#15131f", hover: "#221f31", border: "#332f47",
            red: "#eb6f92", green: "#9ccfd8", yellow: "#f6c177"
        },
        "kanagawa": {
            name: "Kanagawa",
            accent: "#7e9cd8", accentText: "#16161d",
            text: "#dcd7ba", muted: "#8a897d",
            surface: "#16161c", hover: "#24242f", border: "#363646",
            red: "#e82424", green: "#98bb6c", yellow: "#e6c384"
        },
        "nord": {
            name: "Nord",
            accent: "#88c0d0", accentText: "#242933",
            text: "#eceff4", muted: "#a5b1c2",
            surface: "#1f242d", hover: "#2e3440", border: "#3e4655",
            red: "#bf616a", green: "#a3be8c", yellow: "#ebcb8b"
        },
        "gruvbox-dark": {
            name: "Gruvbox Dark",
            accent: "#d79921", accentText: "#1d2021",
            text: "#ebdbb2", muted: "#a89984",
            surface: "#1b1c1d", hover: "#2c2a28", border: "#3c3836",
            red: "#fb4934", green: "#b8bb26", yellow: "#fabd2f"
        }
    })

    property string paletteId: "tokyo-night"
    readonly property var palette: root.palettes[root.paletteId] ?? root.palettes["tokyo-night"]

    readonly property color island: "#000000"
    readonly property color indicator: "#ffffff"
    readonly property color indicatorDim: "#4d4d4d"
    readonly property color good: "#32d74b"
    readonly property color warn: "#ffd60a"
    readonly property color bad: "#ff453a"

    property color surface: root.palette.surface
    property color hover: root.palette.hover
    property color border: root.palette.border
    property color text: root.palette.text
    property color muted: root.palette.muted
    property color accent: root.palette.accent
    property color accentText: root.palette.accentText
    property color red: root.palette.red
    property color green: root.palette.green
    property color yellow: root.palette.yellow

    readonly property color rim: Qt.rgba(1, 1, 1, 0.09)
    readonly property color rowFill: Qt.rgba(1, 1, 1, 0.045)
    readonly property color rowHover: Qt.rgba(1, 1, 1, 0.095)

    Behavior on surface    { ColorAnimation { duration: 240 } }
    Behavior on hover      { ColorAnimation { duration: 240 } }
    Behavior on border     { ColorAnimation { duration: 240 } }
    Behavior on text       { ColorAnimation { duration: 240 } }
    Behavior on muted      { ColorAnimation { duration: 240 } }
    Behavior on accent     { ColorAnimation { duration: 240 } }
    Behavior on accentText { ColorAnimation { duration: 240 } }

    readonly property string fontFamily: "Inter"
    readonly property string fontMono: "JetBrainsMono Nerd Font Mono"
    readonly property int fontLabel: 10
    readonly property int fontSmall: 11
    readonly property int fontRegular: 13
    readonly property int fontMedium: 14
    readonly property int fontLarge: 16
    readonly property int fontFigure: 22
    readonly property int fontDisplay: 68

    readonly property int barHeight: 26
    readonly property int barTopMargin: 2
    readonly property int barSideMargin: 8
    readonly property int barReserve: 28
    readonly property int notchRadius: 6
    readonly property int islandRadius: 18
    readonly property int cardMark: 44
    readonly property int cardPad: 18
    readonly property int cardGap: 14
    readonly property int rowHeight: 34
    readonly property int radiusSmall: 8
    readonly property int radiusMedium: 12
    readonly property int durationFast: 140
    readonly property int durationMedium: 220

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/lean-shell"
    readonly property string statePath: root.stateDir + "/theme"

    readonly property FileView store: FileView {
        path: root.statePath
        printErrors: false
        onLoaded: {
            const id = text().trim()
            if (root.palettes[id])
                root.paletteId = id
        }
    }

    function setPalette(id: string): bool {
        if (!root.palettes[id])
            return false
        root.paletteId = id
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && printf \"%s\\n\" \"$2\" > \"$1/theme\"", "_", root.stateDir, id])
        return true
    }

    function listPalettes(): var {
        return Object.keys(root.palettes)
    }
}
