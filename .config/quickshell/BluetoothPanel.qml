import QtQuick

Column {
    id: root

    spacing: 12

    Component.onDestruction: Network.setBtDiscovering(false)

    CardHeader {
        title: "Bluetooth"
        subtitle: !Network.btAvailable ? "Unavailable"
            : (!Network.btEnabled ? "Adapter off"
            : (Network.btConnectedCount > 0 ? Network.btLabel : "On · nothing connected"))
        glyph: Network.btIcon
        glyphColor: Network.btEnabled ? Network.btRingColor : Theme.muted
        ringProgress: Network.btRingProgress
        ringColor: Network.btRingColor

        Text {
            visible: Network.btEnabled
            anchors.verticalCenter: parent.verticalCenter
            text: Network.btDiscovering ? "Scanning" : "Scan"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
            color: Network.btDiscovering || scanMouse.containsMouse ? Theme.accent : Theme.muted
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            MouseArea {
                id: scanMouse
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Network.setBtDiscovering(!Network.btDiscovering)
            }
        }

        ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: Network.btEnabled
            onToggled: Network.toggleBluetooth()
        }
    }

    Text {
        visible: Network.btEnabled && Network.namedBtDevices.length === 0
        text: "No devices found"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSmall
        color: Theme.muted
    }

    Flickable {
        visible: Network.btEnabled && Network.namedBtDevices.length > 0
        width: parent.width
        height: Math.min(btCol.implicitHeight, 292)
        contentHeight: btCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: btCol
            width: parent.width
            spacing: 4

            Repeater {
                model: Network.btEnabled ? Network.namedBtDevices.slice(0, 12) : []

                Rectangle {
                    id: entry
                    required property var modelData
                    readonly property bool hasBat: Boolean(entry.modelData.batteryAvailable)
                    readonly property real batFrac: entry.hasBat ? Math.max(0, Math.min(1, entry.modelData.battery)) : 0
                    readonly property color batTint: Network.batteryColor(entry.batFrac)

                    width: parent.width
                    height: Theme.rowHeight + 8
                    radius: Theme.radiusSmall + 2
                    color: entry.modelData.connected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                        : (entryMouse.containsMouse ? Theme.rowHover : Theme.rowFill)
                    border.width: entry.modelData.connected ? 1 : 0
                    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.30)
                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    RingIndicator {
                        id: devRing
                        width: 26
                        height: 26
                        thickness: 2.3
                        progress: entry.hasBat ? entry.batFrac : (entry.modelData.connected ? 1 : 0)
                        trackColor: Theme.indicatorDim
                        fillColor: entry.hasBat ? entry.batTint : (entry.modelData.connected ? Theme.accent : Theme.indicatorDim)
                        anchors.left: parent.left
                        anchors.leftMargin: 9
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: entry.modelData.connected ? "󰂱" : "󰂯"
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: entry.hasBat ? entry.batTint : (entry.modelData.connected ? Theme.accent : Theme.muted)
                        }
                    }

                    Column {
                        anchors.left: devRing.right
                        anchors.leftMargin: 10
                        anchors.right: rightSide.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: entry.modelData.name || entry.modelData.address || "Device"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSmall + 1
                            font.weight: entry.modelData.connected ? Font.DemiBold : Font.Normal
                            color: entry.modelData.connected ? Theme.text : Theme.muted
                        }

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: {
                                if (entry.modelData.pairing) return "Pairing..."
                                return entry.modelData.connected ? "Connected" : (entry.modelData.paired ? "Paired" : "Available")
                            }
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: entry.modelData.connected ? Theme.accent : Theme.muted
                        }
                    }

                    Row {
                        id: rightSide
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Text {
                            visible: entry.hasBat
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${Math.round(entry.batFrac * 100)}%`
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontLabel
                            color: entry.batTint
                        }

                        Text {
                            visible: entry.modelData.paired && (entryMouse.containsMouse || forgetMouse.containsMouse)
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰆴"
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            color: forgetMouse.containsMouse ? Theme.red : Theme.muted

                            MouseArea {
                                id: forgetMouse
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Network.forgetBtDevice(entry.modelData)
                            }
                        }

                        Text {
                            visible: entry.modelData.connected
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰄬"
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontRegular
                            color: Theme.accent
                        }
                    }

                    MouseArea {
                        id: entryMouse
                        anchors.fill: parent
                        anchors.rightMargin: entry.modelData.paired ? 30 : 0
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                Network.forgetBtDevice(entry.modelData)
                            else
                                Network.connectBtDevice(entry.modelData)
                        }
                    }
                }
            }
        }
    }

    Text {
        visible: Network.btEnabled && Network.unnamedBtCount > 0
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: `${Network.unnamedBtCount} unnamed nearby`
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontLabel
        color: Theme.muted
    }
}
