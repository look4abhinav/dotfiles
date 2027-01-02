pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    signal changed(string icon, string label, real fraction, color tint)

    property bool suppressOsd: false
    property bool _armed: false
    property int _lastPct: -1

    property string device: "intel_backlight"
    property int maximum: 0
    property int raw: 0
    property bool nightLight: false
    property int nightTemp: 4000
    property bool sunsetAvailable: false

    readonly property bool available: root.maximum > 0
    readonly property int percent: root.available ? Math.max(0, Math.min(100, Math.round(root.raw * 100 / root.maximum))) : 0

    readonly property string icon: {
        if (root.percent < 34) return "󰃞"
        if (root.percent < 67) return "󰃟"
        return "󰃠"
    }

    readonly property color tint: root.colorFor(root.percent)

    function colorFor(pct: int): color {
        if (root.nightLight) return "#ff9f0a"
        if (pct >= 70) return "#ffd60a"
        if (pct >= 34) return "#f5c563"
        return Theme.accent
    }

    readonly property Timer armTimer: Timer {
        interval: 600
        running: true
        onTriggered: {
            root._lastPct = root.percent
            root._armed = true
        }
    }

    onPercentChanged: {
        if (!root._armed || !root.available || root.suppressOsd)
            return
        if (root.percent === root._lastPct)
            return
        root._lastPct = root.percent
        root.changed(root.icon, `${root.percent}%`, root.percent / 100, root.tint)
    }

    readonly property FileView maxView: FileView {
        path: root.device === "" ? "" : `/sys/class/backlight/${root.device}/max_brightness`
        onLoaded: root.maximum = parseInt(text().trim()) || 0
    }

    readonly property FileView levelView: FileView {
        path: root.device === "" ? "" : `/sys/class/backlight/${root.device}/brightness`
        watchChanges: true
        onLoaded: root.raw = parseInt(text().trim()) || 0
        onFileChanged: reload()
    }

    readonly property Process discover: Process {
        command: ["sh", "-c", "ls -1 /sys/class/backlight 2>/dev/null | head -n 1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.trim()
                if (found !== "")
                    root.device = found
            }
        }
    }

    readonly property Process probeSunset: Process {
        command: ["sh", "-c", "command -v hyprsunset >/dev/null 2>&1 && echo 1 || echo 0"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.sunsetAvailable = text.trim() === "1"
        }
    }

    readonly property Process sunsetProc: Process {
        command: ["hyprsunset", "--temperature", String(root.nightTemp)]
        running: root.sunsetAvailable && root.nightLight
    }

    function setPercent(pct: int, notify: bool): void {
        if (!root.available) return
        const clamped = Math.max(1, Math.min(100, pct))
        if (!notify)
            root._lastPct = clamped
        root.raw = Math.round(root.maximum * clamped / 100)
        Quickshell.execDetached(["brightnessctl", "--quiet", "-d", root.device, "set", `${clamped}%`])
        if (notify && !root.suppressOsd) {
            root._lastPct = clamped
            root.changed(root.icon, `${clamped}%`, clamped / 100, root.colorFor(clamped))
        }
    }

    function step(delta: int): void {
        if (delta === 0) return
        let target
        if (delta > 0)
            target = root.percent < 5 ? 5 : (Math.floor(root.percent / 5) + 1) * 5
        else
            target = root.percent <= 5 ? 1 : Math.max(5, Math.ceil(root.percent / 5) * 5 - 5)
        root.setPercent(target, true)
    }

    function toggleNightLight(): void {
        if (root.sunsetAvailable)
            root.nightLight = !root.nightLight
    }
}
