pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    signal copied(string icon, string label)

    property var items: []
    property bool _ignoreNext: false

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string cacheDir: `${root.homeDir}/.cache/lean-shell/clip`
    readonly property string copyTmp: `${root.homeDir}/.cache/lean-shell/copy.txt`
    readonly property string storePath: `${root.homeDir}/.local/state/lean-shell/clipboard.json`
    readonly property int maxItems: 80
    readonly property int maxTextChars: 65536

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", root.cacheDir, `${root.homeDir}/.local/state/lean-shell`])
    }

    Component.onDestruction: {
        root.watcher.running = false
    }

    readonly property FileView storeFile: FileView {
        path: root.storePath
        blockWrites: true
        printErrors: false
        onLoaded: root.loadItems(text())
        onLoadFailed: root.items = []
    }

    readonly property FileView copyFile: FileView {
        path: root.copyTmp
        blockWrites: true
        printErrors: false
    }

    readonly property Timer ignoreReset: Timer {
        interval: 700
        onTriggered: root._ignoreNext = false
    }

    readonly property Timer readDebounce: Timer {
        interval: 90
        onTriggered: {
            if (root._ignoreNext) {
                root._ignoreNext = false
                root.ignoreReset.stop()
                return
            }
            if (!root.typesProc.running)
                root.typesProc.running = true
        }
    }

    readonly property Process watcher: Process {
        command: ["wl-paste", "--watch", "echo", "changed"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.trim() !== "")
                    root.readDebounce.restart()
            }
        }
        onExited: root.restartWatcher.restart()
    }

    readonly property Timer restartWatcher: Timer {
        interval: 1500
        onTriggered: {
            if (!root.watcher.running)
                root.watcher.running = true
        }
    }

    readonly property Process typesProc: Process {
        command: ["wl-paste", "--list-types"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").map(s => s.trim()).filter(Boolean)
                if (lines.length === 0 || lines.includes("x-kde-passwordManagerHint"))
                    return
                if (lines.includes("text/plain;charset=utf-8")) {
                    if (!root.textProc.running) {
                        root.textProc.command = ["wl-paste", "--no-newline", "--type", "text/plain;charset=utf-8"]
                        root.textProc.running = true
                    }
                } else if (lines.includes("text/plain")) {
                    if (!root.textProc.running) {
                        root.textProc.command = ["wl-paste", "--no-newline", "--type", "text/plain"]
                        root.textProc.running = true
                    }
                } else if (lines.includes("image/png")) {
                    if (!root.imageProc.running) root.imageProc.running = true
                }
            }
        }
    }

    readonly property Process textProc: Process {
        command: ["wl-paste", "--no-newline", "--type", "text/plain"]
        stdout: StdioCollector {
            onStreamFinished: root.addText(text)
        }
    }

    readonly property Process imageProc: Process {
        command: [
            "sh", "-c",
            "set -eu; dir=\"$1\"; mkdir -p \"$dir\"; tmp=\"$dir/.tmp-$$\"; trap 'rm -f \"$tmp\"' EXIT; wl-paste --type image/png > \"$tmp\"; [ -s \"$tmp\" ] || exit 0; h=$(sha256sum \"$tmp\" | cut -d\" \" -f1); out=\"$dir/$h.png\"; [ -f \"$out\" ] || mv \"$tmp\" \"$out\"; sz=$(wc -c < \"$out\" | tr -d \" \"); printf \"%s\\t%s\\t%s\\n\" \"$h\" \"$out\" \"$sz\"",
            "_",
            root.cacheDir
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim()
                if (!line) return
                const parts = line.split("\t")
                if (parts.length < 3) return
                root.addImage(parts[0], parts[1], Number(parts[2]) || 0)
            }
        }
    }

    function loadItems(raw: string): void {
        if (!raw || raw.trim() === "") {
            root.items = []
            return
        }
        try {
            const parsed = JSON.parse(raw)
            if (Array.isArray(parsed))
                root.items = parsed.slice(0, root.maxItems)
        } catch (err) {
            root.items = []
        }
    }

    function persist(): void {
        root.storeFile.setText(JSON.stringify(root.items))
    }

    function previewOf(entry: var): string {
        if (!entry) return ""
        if (entry.type === "image")
            return `Image (${root.formatSize(entry.size || 0)})`
        return (entry.text || "").replace(/\s+/g, " ").trim()
    }

    function formatSize(bytes: int): string {
        if (bytes < 1024) return `${bytes} B`
        if (bytes < 1024 * 1024) return `${Math.round(bytes / 1024)} KB`
        return `${(bytes / (1024 * 1024)).toFixed(1)} MB`
    }

    function formatTime(ts: real): string {
        const diff = Math.max(0, Math.floor((Date.now() - ts) / 1000))
        if (diff < 60) return "now"
        if (diff < 3600) return `${Math.floor(diff / 60)}m`
        if (diff < 86400) return `${Math.floor(diff / 3600)}h`
        return `${Math.floor(diff / 86400)}d`
    }

    function addText(raw: string): void {
        if (!raw || raw.trim() === "") return
        const value = raw.length > root.maxTextChars ? raw.slice(0, root.maxTextChars) : raw
        const next = [{
            type: "text",
            id: `t:${value.length}:${value.slice(0, 64)}`,
            text: value,
            path: "",
            size: value.length,
            ts: Date.now()
        }]
        for (const item of root.items) {
            if (item.type === "text" && item.text === value)
                continue
            next.push(item)
            if (next.length >= root.maxItems) break
        }
        root.items = next
        root.persist()
    }

    function addImage(hash: string, path: string, size: int): void {
        if (!hash || !path) return
        const next = [{
            type: "image",
            id: `i:${hash}`,
            text: "",
            path: path,
            size: size,
            ts: Date.now()
        }]
        for (const item of root.items) {
            if (item.type === "image" && item.id === `i:${hash}`)
                continue
            next.push(item)
            if (next.length >= root.maxItems) break
        }
        root.items = next
        root.persist()
    }

    function copyItem(entry: var): void {
        if (!entry) return
        root._ignoreNext = true
        root.ignoreReset.restart()

        const next = [Object.assign({}, entry, { ts: Date.now() })]
        for (const item of root.items) {
            const same = entry.type === "text"
                ? (item.type === "text" && item.text === entry.text)
                : (item.type === "image" && item.id === entry.id)
            if (!same) next.push(item)
        }
        root.items = next
        root.persist()

        if (entry.type === "image") {
            Quickshell.execDetached(["sh", "-c", "wl-copy --type image/png < \"$1\"", "_", entry.path])
            root.copied("󰋩", "Image copied")
        } else {
            root.copyFile.setText(entry.text || "")
            Quickshell.execDetached(["sh", "-c", "wl-copy < \"$1\"", "_", root.copyTmp])
            root.copied("󰅍", "Copied")
        }
    }

    function removeItem(entry: var): void {
        if (!entry) return
        const next = root.items.filter(item => {
            if (entry.type === "text")
                return !(item.type === "text" && item.text === entry.text)
            return !(item.type === "image" && item.id === entry.id)
        })
        if (entry.type === "image" && entry.path)
            Quickshell.execDetached(["rm", "-f", entry.path])
        root.items = next
        root.persist()
    }

    function clear(): void {
        root.items = []
        root.persist()
        Quickshell.execDetached(["sh", "-c", "rm -f \"$1\"/*.png", "_", root.cacheDir])
    }
}
