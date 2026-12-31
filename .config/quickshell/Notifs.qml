pragma Singleton

import QtQuick
import Quickshell.Services.Notifications

QtObject {
    id: root

    property var current: null
    readonly property bool visible: root.current !== null
    readonly property bool critical: root.current !== null && root.current.urgency === NotificationUrgency.Critical

    readonly property Timer expiry: Timer {
        interval: root.critical ? 8000 : 5000
        onTriggered: root.dismiss()
    }

    readonly property NotificationServer server: NotificationServer {
        keepOnReload: true
        imageSupported: true
        bodySupported: true
        actionsSupported: true

        onNotification: notification => {
            notification.tracked = true
            root.show(notification)
        }
    }

    function show(notification: var): void {
        if (root.current && root.current !== notification) {
            const old = root.current
            old.dismiss()
        }
        root.current = notification
        notification.closed.connect(() => {
            if (root.current === notification)
                root.current = null
        })
        expiry.restart()
    }

    function defaultAction(n: var): var {
        if (!n || !n.actions) return null
        for (const a of n.actions)
            if (a.identifier === "default")
                return a
        return null
    }

    function buttonsOf(n: var): var {
        if (!n || !n.actions) return []
        return n.actions.filter(a => a.identifier !== "default" && a.text !== "").slice(0, 2)
    }

    function invoke(action: var): void {
        if (action) action.invoke()
        root.dismiss()
    }

    function dismiss(): void {
        expiry.stop()
        const n = root.current
        root.current = null
        if (n) n.dismiss()
    }
}
