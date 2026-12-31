pragma Singleton

import QtQuick
import Quickshell.Services.Pipewire

QtObject {
    id: root

    signal changed(string icon, string label, real fraction, color tint)

    property bool suppressOsd: false
    property bool _armed: false
    property int _lastVol: -1
    property bool _lastMuted: false

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: root.sink !== null && root.sink.ready && root.sink.audio !== null
    readonly property bool sourceReady: root.source !== null && root.source.ready && root.source.audio !== null

    readonly property int volume: root.ready ? Math.round(root.sink.audio.volume * 100) : 0
    readonly property bool muted: root.ready && root.sink.audio.muted
    readonly property int sourceVolume: root.sourceReady ? Math.round(root.source.audio.volume * 100) : 0
    readonly property bool sourceMuted: root.sourceReady && root.source.audio.muted

    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sourceCandidates: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
    readonly property var inputs: root.sourceCandidates.filter(n => n.ready && (n.properties?.["media.class"] ?? "") === "Audio/Source")
    readonly property var streams: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream && n.audio)

    readonly property string icon: root.iconFor(root.volume, root.muted || !root.ready)
    readonly property color tint: root.colorFor(root.volume, root.muted || !root.ready)
    readonly property string sourceIcon: (!root.sourceReady || root.sourceMuted || root.sourceVolume === 0) ? "󰍭" : "󰍬"
    readonly property color sourceTint: root.colorFor(root.sourceVolume, !root.sourceReady || root.sourceMuted)

    // Bind sink/source and unbound source candidates so media.class populates and volume writes succeed.
    readonly property PwObjectTracker tracker: PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n !== null).concat(root.outputs).concat(root.sourceCandidates).concat(root.streams)
    }

    readonly property Timer armTimer: Timer {
        interval: 600
        running: true
        onTriggered: {
            root._lastVol = root.volume
            root._lastMuted = root.muted
            root._armed = true
        }
    }

    readonly property Timer osdDebounce: Timer {
        interval: 35
        onTriggered: {
            if (!root._armed || !root.ready || root.suppressOsd)
                return
            if (root.volume === root._lastVol && root.muted === root._lastMuted)
                return
            root._lastVol = root.volume
            root._lastMuted = root.muted
            const frac = root.muted ? 0 : Math.max(0, Math.min(1, root.volume / 100))
            const label = root.muted ? "Muted" : `${root.volume}%`
            root.changed(root.iconFor(root.volume, root.muted), label, frac, root.colorFor(root.volume, root.muted))
        }
    }

    onVolumeChanged: {
        if (root._armed)
            osdDebounce.restart()
    }

    onMutedChanged: {
        if (root._armed)
            osdDebounce.restart()
    }

    function colorFor(pct: int, isMuted: bool): color {
        if (isMuted || pct === 0) return Theme.indicatorDim
        if (pct > 85) return Theme.bad
        if (pct > 65) return Theme.warn
        return Theme.accent
    }

    function iconFor(pct: int, isMuted: bool): string {
        if (isMuted || pct === 0) return "󰖁"
        if (pct < 34) return "󰕿"
        if (pct < 67) return "󰖀"
        return "󰕾"
    }

    function nodeName(node: var): string {
        if (!node) return ""
        return node.description || node.nickname || node.name || "Device"
    }

    function streamName(node: var): string {
        if (!node) return "App"
        const props = node.properties || ({})
        return props["application.name"] || props["media.name"] || node.description || node.name || "App"
    }

    function setVolume(pct: int, notify: bool): void {
        if (!root.ready) return
        const clamped = Math.max(0, Math.min(100, pct))
        if (!notify) {
            root._lastVol = clamped
            root._lastMuted = false
        }
        root.sink.audio.muted = false
        root.sink.audio.volume = clamped / 100
        if (notify && !root.suppressOsd) {
            root._lastVol = clamped
            root._lastMuted = false
            root.changed(root.iconFor(clamped, false), `${clamped}%`, clamped / 100, root.colorFor(clamped, false))
        }
    }

    function adjust(delta: int): void { root.setVolume(root.volume + delta, true) }

    function toggleMute(): void {
        if (!root.ready) return
        const mutedNow = !root.sink.audio.muted
        root.sink.audio.muted = mutedNow
        if (!root.suppressOsd) {
            root._lastVol = root.volume
            root._lastMuted = mutedNow
            root.changed(root.iconFor(root.volume, mutedNow), mutedNow ? "Muted" : `${root.volume}%`, mutedNow ? 0 : root.volume / 100, root.colorFor(root.volume, mutedNow))
        }
    }

    function setSourceVolume(pct: int): void {
        if (!root.sourceReady) return
        root.source.audio.muted = false
        root.source.audio.volume = Math.max(0, Math.min(100, pct)) / 100
    }

    function toggleSourceMute(): void {
        if (root.sourceReady)
            root.source.audio.muted = !root.source.audio.muted
    }

    function setStreamVolume(node: var, pct: int): void {
        if (!node || !node.audio) return
        node.audio.muted = false
        node.audio.volume = Math.max(0, Math.min(100, pct)) / 100
    }

    function toggleStreamMute(node: var): void {
        if (node && node.audio)
            node.audio.muted = !node.audio.muted
    }

    function chooseOutput(node: var): void {
        if (node) Pipewire.preferredDefaultAudioSink = node
    }

    function chooseInput(node: var): void {
        if (node) Pipewire.preferredDefaultAudioSource = node
    }
}
