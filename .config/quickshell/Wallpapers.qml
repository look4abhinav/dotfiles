pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    signal applied(string icon, string label)
    signal thumbReady(string key)

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || `${root.homeDir}/.cache`) + "/lean-shell/thumbs"

    property string directory: ""
    property var items: []
    property var folders: []
    property string current: ""
    property bool loading: false
    property bool loaded: false

    property var _thumbSet: ({})
    property var _queue: []
    property var _queued: ({})
    property var _inFlight: ({})
    property var _activeBatch: []

    Component.onDestruction: {
        root.thumbProc.running = false
    }

    function fileUrl(path: string): string {
        if (!path) return ""
        return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/")
    }

    function thumbPathForKey(key: string): string {
        return `${root.thumbDir}/${key}.jpg`
    }

    function thumbUrlIfCached(key: string): string {
        if (!key || !root._thumbSet[key]) return ""
        return root.fileUrl(root.thumbPathForKey(key))
    }

    function requestThumb(key: string, path: string): void {
        if (!key || !path || root._thumbSet[key] || root._queued[key] || root._inFlight[key])
            return
        root._queued[key] = true
        root._queue.push({ key: key, path: path })
        root.batchTimer.restart()
    }

    function _pumpThumbs(): void {
        if (root.thumbProc.running || root._queue.length === 0)
            return
        const count = Math.min(24, root._queue.length)
        const batch = root._queue.splice(root._queue.length - count, count).reverse()
        const cmd = [
            "sh", "-c",
            'dir="$1"; shift; mkdir -p "$dir"; ' +
            'while [ "$#" -ge 2 ]; do printf "%s\\0%s\\0" "$1" "$2"; shift 2; done | ' +
            'xargs -0 -n 2 -P 6 sh -c \'dir="$1"; src="$2"; key="$3"; dst="$dir/$key.jpg"; tmp="$dst.$$.tmp"; ' +
            'if [ ! -s "$dst" ]; then magick "$src" -delete 1--1 -auto-orient -thumbnail "420x260^" -gravity center -extent 420x260 -strip -quality 80 "jpeg:$tmp" 2>/dev/null && mv -f "$tmp" "$dst" || rm -f "$tmp"; fi; ' +
            'if [ -s "$dst" ]; then printf "%s\\n" "$key"; fi\' _ "$dir"',
            "_", root.thumbDir
        ]
        root._activeBatch = []
        for (const entry of batch) {
            delete root._queued[entry.key]
            root._inFlight[entry.key] = true
            root._activeBatch.push(entry.key)
            cmd.push(entry.path)
            cmd.push(entry.key)
        }
        root.thumbProc.command = cmd
        root.thumbProc.running = true
    }

    function ensureLoaded(): void {
        if (!root.loaded && !root.loading)
            root.refresh()
        else
            root.refreshCurrent()
    }

    function refresh(): void {
        if (root.loading) return
        root.loading = true
        root.refreshCurrent()
        root.scanProc.running = false
        root.scanProc.running = true
    }

    function refreshCurrent(): void {
        root.queryProc.running = false
        root.queryProc.running = true
    }

    function apply(path: string): void {
        if (!path) return
        root.current = path
        Quickshell.execDetached([
            "awww", "img", path,
            "--resize", "crop",
            "--transition-type", "wipe",
            "--transition-angle", "30",
            "--transition-duration", "0.6",
            "--transition-fps", "60"
        ])
        const file = path.split("/").pop() || path
        const stem = file.replace(/\.[^.]+$/, "")
        root.applied("󰸉", stem)
    }

    function parseScan(output: string): void {
        const lines = output.split("\n")
        const base = (lines.shift() || "").trim().replace(/\/+$/, "")
        root.directory = base

        const cached = ({})
        let i = 0
        while (i < lines.length) {
            const line = lines[i].trim()
            i += 1
            if (line === "---") break
            if (line) cached[line] = true
        }
        root._thumbSet = cached

        if (!base) {
            root.items = []
            root.folders = []
            root.loading = false
            root.loaded = true
            return
        }

        const prefix = base + "/"
        const parsed = []
        const counts = ({})

        for (; i < lines.length; i += 1) {
            const path = lines[i].trim()
            if (!path) continue
            const rel = path.startsWith(prefix) ? path.slice(prefix.length) : path
            const slash = rel.lastIndexOf("/")
            const folder = slash >= 0 ? rel.slice(0, slash) : ""
            const topFolder = folder ? folder.split("/")[0] : ""
            const file = slash >= 0 ? rel.slice(slash + 1) : rel
            const stem = file.replace(/\.[^.]+$/, "")
            parsed.push({
                key: Qt.md5(path),
                path: path,
                name: stem,
                file: file,
                folder: folder,
                topFolder: topFolder
            })
            if (topFolder)
                counts[topFolder] = (counts[topFolder] || 0) + 1
        }

        parsed.sort((a, b) => {
            const ka = (a.folder ? a.folder + "/" : "") + a.file
            const kb = (b.folder ? b.folder + "/" : "") + b.file
            return ka.localeCompare(kb)
        })

        const folderList = Object.keys(counts)
            .sort((a, b) => a.localeCompare(b))
            .map(name => ({ name: name, count: counts[name] }))

        root.items = parsed
        root.folders = folderList
        root.loading = false
        root.loaded = true
    }

    readonly property Timer batchTimer: Timer {
        interval: 35
        onTriggered: root._pumpThumbs()
    }

    readonly property Process thumbProc: Process {
        stdout: SplitParser {
            onRead: line => {
                const key = line.trim()
                if (!key) return
                root._thumbSet[key] = true
                delete root._inFlight[key]
                root.thumbReady(key)
            }
        }
        onExited: {
            for (const key of root._activeBatch)
                delete root._inFlight[key]
            root._activeBatch = []
            if (root._queue.length > 0)
                root._pumpThumbs()
        }
    }

    readonly property Process scanProc: Process {
        command: [
            "sh", "-c",
            "tdir=\"$1\"; mkdir -p \"$tdir\"; dir=''; for d in \"$HOME/Nextcloud/Wallpapers\" \"$HOME/Pictures/Wallpapers\"; do if [ -d \"$d\" ]; then dir=\"$d\"; break; fi; done; printf '%s\\n' \"$dir\"; ls -1 \"$tdir\" 2>/dev/null | sed 's/\\.jpg$//'; printf '%s\\n' '---'; [ -n \"$dir\" ] && exec fd --type f -e jpg -e jpeg -e png -e webp -e gif . \"$dir\"",
            "_", root.thumbDir
        ]
        stdout: StdioCollector {
            onStreamFinished: root.parseScan(text)
        }
    }

    readonly property Process queryProc: Process {
        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/image:\s*(.+)/)
                if (match && match[1])
                    root.current = match[1].trim()
            }
        }
    }
}
