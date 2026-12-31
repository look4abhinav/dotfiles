import QtQuick
import Quickshell

Row {
    id: root

    signal closed()
    spacing: 10

    readonly property var actions: [
        { label: "Lock", icon: "󰌾", run: () => LockState.lock() },
        { label: "Suspend", icon: "󰤄", run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { label: "Reboot", icon: "󰜉", run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { label: "Power off", icon: "󰐥", danger: true, run: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    ]

    Repeater {
        model: root.actions

        Rectangle {
            id: tile
            required property var modelData
            width: 82
            height: 64
            radius: Theme.radiusMedium
            readonly property color tone: tile.modelData.danger ? Theme.bad : Theme.accent
            color: bMouse.containsMouse ? Qt.rgba(tile.tone.r, tile.tone.g, tile.tone.b, 0.22) : Theme.rowFill
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            Column {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 24
                    height: 24
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.icon
                    font.family: Theme.fontMono
                    font.pixelSize: 20
                    color: tile.modelData.danger ? Theme.bad : (bMouse.containsMouse ? tile.tone : Theme.text)
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.label
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                    color: Theme.muted
                }
            }

            MouseArea {
                id: bMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const run = tile.modelData.run
                    root.closed()
                    if (run) run()
                }
            }
        }
    }
}
