pragma Singleton

import QtQuick
import Quickshell.Services.Pam

QtObject {
    id: root

    property bool locked: false
    property bool busy: false
    property string error: ""

    readonly property PamContext pam: PamContext {
        config: "login"

        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) {
                root.error = ""
                root.locked = false
                return
            }
            root.error = result === PamResult.MaxTries ? "Too many attempts" : "Wrong password"
            root.arm()
        }

        onError: () => {
            root.busy = false
            root.error = "Auth unavailable"
        }
    }

    function lock(): void {
        if (root.locked) return
        root.error = ""
        root.locked = true
        root.arm()
    }

    function arm(): void {
        if (root.pam.active) root.pam.abort()
        root.pam.start()
    }

    function submit(password: string): void {
        if (!root.locked || root.busy || password === "") return
        if (!root.pam.responseRequired) {
            root.arm()
            return
        }
        root.error = ""
        root.busy = true
        root.pam.respond(password)
    }
}
