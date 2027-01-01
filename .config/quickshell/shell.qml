//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
    id: root

    property bool barHidden: false

    Component.onCompleted: {
        void Theme.paletteId
        void Notifs.current
        void Brightness.available
        void Audio.volume
        void Media.available
        void Power.hasBattery
        void Network.wifiEnabled
        void Clipboard.items
    }

    function activeBar(): var {
        for (const bar of bars.instances)
            return bar
        return null
    }

    function closeAll(except: string): void {
        if (except !== "launcher") launcherOverlay.open = false
        if (except !== "clipboard") clipboardOverlay.open = false
        if (except !== "wallpapers") wallpaperOverlay.open = false
        if (except !== "capture") Capture.cancel()
        if (except !== "bar") {
            const b = root.activeBar()
            if (b) b.close()
        }
    }

    function broadcastOsd(icon: string, label: string, fraction: real, tint: color): void {
        for (const bar of bars.instances)
            bar.island.showOsd(icon, label, fraction, tint)
    }

    function toggleClipboard(): void {
        const next = !clipboardOverlay.open
        root.closeAll("clipboard")
        clipboardOverlay.open = next
    }

    function toggleWallpapers(): void {
        const next = !wallpaperOverlay.open
        root.closeAll("wallpapers")
        wallpaperOverlay.open = next
    }

    function toggleLauncher(): void {
        const next = !launcherOverlay.open
        root.closeAll("launcher")
        launcherOverlay.open = next
    }

    function startCapture(mode: string, dest: string): void {
        root.closeAll("capture")
        Capture.start(mode, dest)
    }

    function pickColor(): void {
        const b = root.activeBar()
        const hadOpen = launcherOverlay.open || clipboardOverlay.open || wallpaperOverlay.open || Capture.open || (b !== null && b.openPanel !== "")
        root.closeAll("")
        Capture.pickColor(hadOpen)
    }

    Connections {
        target: Audio
        function onChanged(icon, label, fraction, tint): void {
            root.broadcastOsd(icon, label, fraction, tint)
        }
    }

    Connections {
        target: Brightness
        function onChanged(icon, label, fraction, tint): void {
            root.broadcastOsd(icon, label, fraction, tint)
        }
    }

    Connections {
        target: Clipboard
        function onCopied(icon, label): void {
            root.broadcastOsd(icon, label, 1, Theme.accent)
        }
    }

    Connections {
        target: Wallpapers
        function onApplied(icon, label): void {
            root.broadcastOsd(icon, label, 1, Theme.accent)
        }
    }

    Variants {
        id: bars
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
            hidden: root.barHidden
        }
    }

    Variants {
        model: Quickshell.screens

        CaptureOverlay {
            required property var modelData
            screen: modelData
        }
    }

    Launcher {
        id: launcherOverlay
        onActionRequested: action => {
            if (action === "clipboard") root.toggleClipboard()
            else if (action === "wallpapers") root.toggleWallpapers()
            else if (action === "captureRegion") root.startCapture("region", "save")
            else if (action === "captureWindow") root.startCapture("window", "save")
            else if (action === "captureScreen") root.startCapture("screen", "save")
            else if (action === "captureEdit") root.startCapture("region", "edit")
            else if (action === "captureText") root.startCapture("region", "text")
            else if (action === "picker") root.pickColor()
        }
    }
    ClipboardOverlay { id: clipboardOverlay }
    WallpaperOverlay { id: wallpaperOverlay }
    Lock {}

    GlobalShortcut {
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: root.toggleLauncher()
    }

    GlobalShortcut {
        name: "clipboard"
        description: "Toggle clipboard history"
        onPressed: root.toggleClipboard()
    }

    GlobalShortcut {
        name: "wallpapers"
        description: "Toggle wallpaper picker"
        onPressed: root.toggleWallpapers()
    }

    GlobalShortcut {
        name: "capture"
        description: "Open screenshot overlay"
        onPressed: root.startCapture("", "")
    }

    GlobalShortcut {
        name: "captureRegion"
        description: "Capture a region"
        onPressed: root.startCapture("region", "save")
    }

    GlobalShortcut {
        name: "captureWindow"
        description: "Capture a window"
        onPressed: root.startCapture("window", "save")
    }

    GlobalShortcut {
        name: "captureScreen"
        description: "Capture the whole screen"
        onPressed: root.startCapture("screen", "save")
    }

    GlobalShortcut {
        name: "captureEdit"
        description: "Capture and annotate a region"
        onPressed: root.startCapture("region", "edit")
    }

    GlobalShortcut {
        name: "captureText"
        description: "Read text from a region"
        onPressed: root.startCapture("region", "text")
    }

    GlobalShortcut {
        name: "picker"
        description: "Pick a colour off the screen"
        onPressed: root.pickColor()
    }

    GlobalShortcut {
        name: "layout"
        description: "Cycle Hyprland layout"
        onPressed: {
            Quickshell.execDetached([
                "sh", "-c",
                "cur=$(hyprctl -j getoption general:layout | jq -r .str); next=master; [ \"$cur\" = master ] && next=dwindle; hyprctl eval \"hl.config({ general = { layout = '$next' } })\" >/dev/null"
            ])
        }
    }

    GlobalShortcut {
        name: "session"
        description: "Toggle session menu"
        onPressed: {
            root.closeAll("bar")
            const b = root.activeBar()
            if (b) b.toggle("session")
        }
    }

    GlobalShortcut {
        name: "lock"
        description: "Lock screen"
        onPressed: {
            root.closeAll("")
            LockState.lock()
        }
    }

    GlobalShortcut {
        name: "lidClosed"
        description: "Lock on lid close"
        onPressed: {
            root.closeAll("")
            LockState.lock()
        }
    }

    GlobalShortcut {
        name: "brightnessUp"
        description: "Raise brightness"
        onPressed: Brightness.step(5)
    }

    GlobalShortcut {
        name: "brightnessDown"
        description: "Lower brightness"
        onPressed: Brightness.step(-5)
    }

    GlobalShortcut {
        name: "dismissNotification"
        description: "Dismiss notification"
        onPressed: Notifs.dismiss()
    }

    GlobalShortcut {
        name: "zen"
        description: "Hide or show the bar"
        onPressed: root.barHidden = !root.barHidden
    }

    IpcHandler {
        target: "theme"

        function get(): string { return Theme.paletteId }
        function list(): string { return Theme.listPalettes().join("\n") }
        function set(id: string): string {
            return Theme.setPalette(id) ? `ok: ${id}` : `unknown palette: ${id}`
        }
    }

    IpcHandler {
        target: "shell"

        function lock(): void { root.closeAll(""); LockState.lock() }
        function launcher(): void { root.toggleLauncher() }
        function clipboard(): void { root.toggleClipboard() }
        function wallpapers(): void { root.toggleWallpapers() }
        function capture(): void { root.startCapture("", "") }
        function captureScreen(): void { root.startCapture("screen", "save") }
        function picker(): void { root.pickColor() }
        function session(): void {
            root.closeAll("bar")
            const b = root.activeBar()
            if (b) b.toggle("session")
        }
        function zen(): void { root.barHidden = !root.barHidden }
    }
}
