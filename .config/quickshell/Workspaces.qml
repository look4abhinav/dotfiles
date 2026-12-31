import QtQuick
import Quickshell.Hyprland

Row {
    id: root

    property int count: 5
    spacing: 7

    readonly property int focusedId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

    function occupied(id: int): bool {
        const list = Hyprland.workspaces.values
        for (let i = 0; i < list.length; i++) {
            const ws = list[i]
            if (ws.id === id && ws.toplevels && ws.toplevels.values.length > 0)
                return true
        }
        return false
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property int wsId: index + 1
            readonly property bool active: root.focusedId === wsId
            readonly property bool hasWindows: root.occupied(wsId)

            width: active ? 16 : (hasWindows ? 9 : 6)
            height: 6
            radius: 3
            anchors.verticalCenter: parent.verticalCenter
            color: active ? Theme.accent : (hasWindows ? Theme.text : Qt.rgba(1, 1, 1, 0.35))
            opacity: active ? 1 : (hasWindows ? 0.6 : 1)

            Behavior on width { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${parent.wsId} })`)
            }
        }
    }
}
