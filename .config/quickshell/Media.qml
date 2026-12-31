pragma Singleton

import QtQuick
import Quickshell.Services.Mpris

QtObject {
    id: root

    readonly property var players: Mpris.players.values

    readonly property MprisPlayer active: {
        for (const p of root.players)
            if (p.isPlaying)
                return p
        return root.players.length > 0 ? root.players[0] : null
    }

    readonly property bool available: root.active !== null
    readonly property bool playing: root.available && root.active.isPlaying
    readonly property string title: root.available ? (root.active.trackTitle || root.active.identity || "") : ""
    readonly property string artist: root.available ? (root.active.trackArtist || "") : ""
    readonly property string artUrl: root.available ? (root.active.trackArtUrl || "") : ""
    readonly property bool canPrev: root.available && root.active.canGoPrevious
    readonly property bool canNext: root.available && root.active.canGoNext
    readonly property bool canToggle: root.available && root.active.canTogglePlaying

    readonly property real length: {
        const reported = root.available ? (root.active.length ?? 0) : 0
        return reported > 0 && reported < 86400 ? reported : 0
    }
    readonly property real position: root.available ? (root.active.position ?? 0) : 0
    readonly property real progress: root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0

    function toggle(): void { if (root.canToggle) root.active.togglePlaying() }
    function next(): void { if (root.canNext) root.active.next() }
    function previous(): void { if (root.canPrev) root.active.previous() }
}
