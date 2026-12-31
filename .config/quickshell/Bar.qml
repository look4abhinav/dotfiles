import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: root

    required property var screen
    property bool hidden: false
    property string openPanel: ""
    property real anchorX: 0
    readonly property alias island: barWindow.island

    onOpenPanelChanged: {
        Audio.suppressOsd = root.openPanel === "sound"
        Brightness.suppressOsd = root.openPanel === "brightness"
    }

    function chipCenter(chip: var): real {
        if (!chip) return barWindow.width / 2
        return chip.mapToItem(barWindow.contentItem, chip.width / 2, 0).x
    }

    function toggle(panel: string, chip = null): void {
        if (root.openPanel === panel) {
            root.openPanel = ""
            return
        }
        root.anchorX = chip ? root.chipCenter(chip) : root.chipCenter(sessionChip)
        root.openPanel = panel
    }

    function close(): void {
        root.openPanel = ""
    }

    PanelWindow {
        screen: root.screen
        anchors { top: true; left: true; right: true }
        implicitHeight: 1
        color: "transparent"
        exclusiveZone: root.hidden ? 0 : Theme.barReserve
        WlrLayershell.layer: WlrLayer.Background
        mask: Region {}
    }

    PanelWindow {
        id: barWindow

        readonly property alias island: island
        screen: root.screen
        visible: !root.hidden
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "lean-bar"

        HyprlandFocusGrab {
            active: root.openPanel !== ""
            windows: [barWindow]
            onCleared: root.close()
        }

        mask: Region {
            width: root.openPanel !== "" ? barWindow.width : 0
            height: root.openPanel !== "" ? barWindow.height : 0

            Region {
                x: leftCluster.x
                y: 0
                width: leftCluster.width
                height: Theme.barHeight + 6
            }
            Region {
                x: island.x - Theme.notchRadius * 2
                y: 0
                width: island.width + Theme.notchRadius * 4
                height: island.height + 6
            }
            Region {
                x: rightCluster.x
                y: 0
                width: rightCluster.width
                height: Theme.barHeight + 6
            }
            Region {
                x: popover.x
                y: popover.y
                width: popover.active ? popover.width : 0
                height: popover.active ? popover.height : 0
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.openPanel !== ""
            onClicked: root.close()
        }

        Row {
            id: leftCluster
            anchors.left: parent.left
            anchors.leftMargin: Theme.barSideMargin
            anchors.top: parent.top
            anchors.topMargin: Theme.barTopMargin
            height: Theme.barHeight
            spacing: 6

            Workspaces {
                anchors.verticalCenter: parent.verticalCenter
                count: 5
            }

            StatusChip {
                id: soundChip
                showRing: true
                ringProgress: Audio.muted ? 0 : Audio.volume / 100
                ringColor: Audio.tint
                icon: Audio.icon
                label: Audio.muted ? "Mute" : `${Audio.volume}%`
                tint: Audio.muted ? Theme.muted : Audio.tint
                active: root.openPanel === "sound"
                onClicked: button => {
                    if (button === Qt.RightButton || button === Qt.MiddleButton)
                        Audio.toggleMute()
                    else
                        root.toggle("sound", soundChip)
                }
                onWheel: delta => Audio.adjust(delta)
            }

            StatusChip {
                id: brightChip
                visible: Brightness.available
                showRing: true
                ringProgress: Brightness.percent / 100
                ringColor: Brightness.tint
                icon: Brightness.icon
                label: `${Brightness.percent}%`
                tint: Brightness.tint
                active: root.openPanel === "brightness"
                onClicked: () => root.toggle("brightness", brightChip)
                onWheel: delta => Brightness.step(delta)
            }
        }

        NotchFillet {
            x: island.x - width
            y: 0
            mirrored: true
            color: island.color
        }

        Island {
            id: island
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
        }

        NotchFillet {
            x: island.x + island.width
            y: 0
            mirrored: false
            color: island.color
        }

        Row {
            id: rightCluster
            anchors.right: parent.right
            anchors.rightMargin: Theme.barSideMargin
            anchors.top: parent.top
            anchors.topMargin: Theme.barTopMargin
            height: Theme.barHeight
            spacing: 6

            StatusChip {
                id: netChip
                showRing: true
                ringProgress: Network.netRingProgress
                ringColor: Network.netRingColor
                icon: Network.netIcon
                label: Network.netLabel
                maxLabelWidth: 130
                tint: Network.wired || Network.wifiConnected ? Network.netRingColor : (Network.wifiEnabled ? Theme.text : Theme.muted)
                active: root.openPanel === "network"
                onClicked: () => root.toggle("network", netChip)
            }

            StatusChip {
                id: btChip
                showRing: true
                ringProgress: Network.btRingProgress
                ringColor: Network.btRingColor
                icon: Network.btIcon
                label: Network.btLabel
                maxLabelWidth: 130
                tint: Network.btEnabled ? (Network.btConnectedCount > 0 ? Network.btRingColor : Theme.text) : Theme.muted
                active: root.openPanel === "bluetooth"
                onClicked: () => root.toggle("bluetooth", btChip)
            }

            StatusChip {
                id: powerChip
                visible: Power.hasBattery
                showRing: true
                ringProgress: Power.percent / 100
                ringColor: Power.tint
                icon: Power.icon
                label: `${Power.percent}%`
                tint: Power.tint
                active: root.openPanel === "power"
                onClicked: () => root.toggle("power", powerChip)
            }

            StatusChip {
                id: sessionChip
                showRing: true
                ringProgress: 1
                ringColor: Theme.bad
                icon: "󰐥"
                tint: Theme.bad
                active: root.openPanel === "session"
                onClicked: () => root.toggle("session", sessionChip)
            }
        }

        Popover {
            id: popover
            openPanel: root.openPanel
            anchorX: root.anchorX
            maxWidth: barWindow.width
            onRequestClose: root.close()
        }
    }
}
