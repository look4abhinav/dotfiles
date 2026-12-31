pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool open: false
    property string mode: "region"
    property string destination: "save"
    property var monitors: []
    property var windows: []
    property var _pendingRect: null
    property bool _instantScreen: false

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string shotDir: `${root.homeDir}/Pictures/Screenshots`

    readonly property Timer grabDelay: Timer {
        interval: 120
        onTriggered: {
            if (!root._pendingRect) return
            const r = root._pendingRect
            root._pendingRect = null
            root.runCapture(r.x, r.y, r.w, r.h, r.dest)
        }
    }

    readonly property Timer pickerDelay: Timer {
        interval: 180
        onTriggered: Quickshell.execDetached(["hyprpicker", "-a", "-n"])
    }

    readonly property Process monitorsProc: Process {
        command: ["hyprctl", "-j", "monitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const raw = JSON.parse(text)
                    root.monitors = Array.isArray(raw) ? raw.map(m => ({
                        name: m.name,
                        x: m.x,
                        y: m.y,
                        w: Math.round(m.width / (m.scale || 1)),
                        h: Math.round(m.height / (m.scale || 1)),
                        focused: Boolean(m.focused),
                        workspaceId: m.activeWorkspace ? m.activeWorkspace.id : -1
                    })) : []
                } catch (err) {
                    root.monitors = []
                }

                if (root._instantScreen) {
                    root._instantScreen = false
                    const target = root.monitors.find(m => m.focused) || root.monitors[0]
                    if (target)
                        root.runCapture(target.x, target.y, target.w, target.h, root.destination)
                    return
                }
                if (!root.clientsProc.running)
                    root.clientsProc.running = true
            }
        }
    }

    readonly property Process clientsProc: Process {
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                const activeIds = {}
                for (const m of root.monitors)
                    activeIds[m.workspaceId] = true
                try {
                    const raw = JSON.parse(text)
                    root.windows = Array.isArray(raw)
                        ? raw.filter(c => c.mapped && !c.hidden && c.workspace && activeIds[c.workspace.id])
                            .map(c => ({
                                x: c.at[0],
                                y: c.at[1],
                                w: c.size[0],
                                h: c.size[1],
                                title: c.title || c.class || "Window",
                                floating: Boolean(c.floating)
                            }))
                            .sort((a, b) => Number(b.floating) - Number(a.floating))
                        : []
                } catch (err) {
                    root.windows = []
                }
                root.open = true
            }
        }
    }

    function monitorFor(name: string): var {
        return root.monitors.find(m => m.name === name) || root.monitors[0] || { name: "", x: 0, y: 0, w: 0, h: 0 }
    }

    function start(modeArg: string, destArg: string): void {
        if (root.open && modeArg === "" && destArg === "") {
            root.open = false
            return
        }
        if (modeArg !== "") root.mode = modeArg
        if (destArg !== "") root.destination = destArg
        root._instantScreen = (modeArg === "screen" && destArg === "save")
        if (!root.monitorsProc.running)
            root.monitorsProc.running = true
    }

    function cancel(): void {
        root.open = false
    }

    function finish(x: real, y: real, w: real, h: real): void {
        const rx = Math.round(x)
        const ry = Math.round(y)
        const rw = Math.round(w)
        const rh = Math.round(h)
        if (rw < 4 || rh < 4) return
        root.open = false
        root._pendingRect = { x: rx, y: ry, w: rw, h: rh, dest: root.destination }
        root.grabDelay.restart()
    }

    function pickColor(waitForClose: bool): void {
        if (waitForClose)
            root.pickerDelay.restart()
        else
            Quickshell.execDetached(["hyprpicker", "-a", "-n"])
    }

    function runCapture(x: int, y: int, w: int, h: int, dest: string): void {
        const geom = `${x},${y} ${w}x${h}`
        if (dest === "edit") {
            Quickshell.execDetached([
                "sh", "-c",
                "set -eu; mkdir -p \"$2\"; stamp=$(date +%Y-%m-%d-%H%M%S); tmp=\"/tmp/shot-$$.png\"; out=\"$2/$stamp.png\"; grim -g \"$1\" \"$tmp\"; setsid -f satty --filename \"$tmp\" --output-filename \"$out\" --early-exit --copy-command wl-copy >/dev/null 2>&1",
                "_", geom, root.shotDir
            ])
            return
        }
        if (dest === "text") {
            Quickshell.execDetached([
                "sh", "-c",
                "set -eu; tmp=\"/tmp/ocr-$$.png\"; trap 'rm -f \"$tmp\"' EXIT; grim -g \"$1\" \"$tmp\"; txt=$(tesseract \"$tmp\" stdout -l eng 2>/dev/null | sed -e 's/[[:space:]]*$//'); if [ -n \"$txt\" ]; then printf \"%s\" \"$txt\" | wl-copy; notify-send -a Screenshot \"Copied text\" \"$(printf \"%s\" \"$txt\" | head -c 140)\"; else notify-send -a Screenshot \"OCR\" \"No text found\"; fi",
                "_", geom
            ])
            return
        }
        Quickshell.execDetached([
            "sh", "-c",
            "set -eu; mkdir -p \"$2\"; out=\"$2/$(date +%Y-%m-%d-%H%M%S).png\"; grim -g \"$1\" \"$out\"; wl-copy --type image/png < \"$out\"; notify-send -a Screenshot -i \"$out\" \"Screenshot saved\" \"$(basename \"$out\") copied to clipboard\"",
            "_", geom, root.shotDir
        ])
    }
}
