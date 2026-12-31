import QtQuick

Column {
    id: root

    property string passwordFor: ""
    spacing: 12

    Component.onCompleted: {
        Network.refreshRadio()
        Network.scan(true)
    }

    CardHeader {
        title: "Wi-Fi"
        subtitle: !Network.wifiEnabled ? "Radio off"
            : (Network.scanning ? "Scanning..."
            : (Network.activeSsid !== "" ? `${Network.activeSsid} · ${Math.round(Network.wifiStrength * 100)}%` : "Not connected"))
        glyph: Network.netIcon
        glyphColor: Network.wifiConnected || Network.wired ? Network.netRingColor : (Network.wifiEnabled ? Theme.indicator : Theme.muted)
        ringProgress: Network.netRingProgress
        ringColor: Network.netRingColor

        Text {
            visible: Network.wifiEnabled
            anchors.verticalCenter: parent.verticalCenter
            text: "Rescan"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
            color: rescanMouse.containsMouse ? Theme.accent : Theme.muted
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            MouseArea {
                id: rescanMouse
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Network.scan(true)
            }
        }

        ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: Network.wifiEnabled
            onToggled: Network.setWifi(!Network.wifiEnabled)
        }
    }

    CardFact {
        name: "Link"
        value: Network.linkLine
    }

    Text {
        visible: Network.error !== ""
        width: parent.width
        text: Network.error
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSmall
        color: Theme.red
        wrapMode: Text.WordWrap
    }

    Flickable {
        width: parent.width
        height: Math.min(netCol.implicitHeight, 292)
        contentHeight: netCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: netCol
            width: parent.width
            spacing: 4

            Repeater {
                model: Network.wifiEnabled ? Network.networks : []

                Rectangle {
                    id: rowRect
                    required property var modelData
                    readonly property color sigTint: Network.signalColor(modelData.signal)
                    width: parent.width
                    height: root.passwordFor === modelData.ssid ? 82 : Theme.rowHeight + 6
                    radius: Theme.radiusSmall + 2
                    color: modelData.active
                        ? Qt.rgba(sigTint.r, sigTint.g, sigTint.b, 0.12)
                        : (rowMouse.containsMouse ? Theme.rowHover : Theme.rowFill)
                    border.width: modelData.active ? 1 : 0
                    border.color: Qt.rgba(sigTint.r, sigTint.g, sigTint.b, 0.32)
                    Behavior on height { NumberAnimation { duration: Theme.durationFast; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (rowRect.modelData.active)
                                Network.disconnectWifi()
                            else if (rowRect.modelData.secured)
                                root.passwordFor = root.passwordFor === rowRect.modelData.ssid ? "" : rowRect.modelData.ssid
                            else
                                Network.connectWifi(rowRect.modelData.ssid, "")
                        }
                    }

                    Item {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: Theme.rowHeight + 6

                        RingIndicator {
                            id: sigRing
                            width: 26
                            height: 26
                            thickness: 2.3
                            progress: rowRect.modelData.signal / 100
                            trackColor: Theme.indicatorDim
                            fillColor: rowRect.sigTint
                            anchors.left: parent.left
                            anchors.leftMargin: 9
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                anchors.centerIn: parent
                                width: 14
                                height: 14
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: Network.signalIcon(rowRect.modelData.signal)
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                color: rowRect.sigTint
                            }
                        }

                        Column {
                            anchors.left: sigRing.right
                            anchors.leftMargin: 10
                            anchors.right: badge.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: rowRect.modelData.ssid
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSmall + 1
                                font.weight: rowRect.modelData.active ? Font.DemiBold : Font.Normal
                                color: Theme.text
                            }

                            Text {
                                text: rowRect.modelData.active
                                    ? `Connected · ${rowRect.modelData.signal}%`
                                    : `${rowRect.modelData.signal}%${rowRect.modelData.secured ? " · Secured" : " · Open"}`
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                color: rowRect.modelData.active ? rowRect.sigTint : Theme.muted
                            }
                        }

                        Text {
                            id: badge
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: Network.busySsid === rowRect.modelData.ssid ? "..." : (rowRect.modelData.active ? "󰄬" : (rowRect.modelData.secured ? "󰌾" : ""))
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSmall
                            color: rowRect.modelData.active ? rowRect.sigTint : Theme.muted
                        }
                    }

                    Row {
                        visible: root.passwordFor === rowRect.modelData.ssid
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 8
                        spacing: 6

                        Rectangle {
                            width: parent.width - 70
                            height: 30
                            radius: 8
                            color: Qt.rgba(0, 0, 0, 0.42)
                            border.width: 1
                            border.color: Theme.border

                            TextInput {
                                id: pwInput
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                verticalAlignment: Text.AlignVCenter
                                echoMode: TextInput.Password
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSmall
                                color: Theme.text
                                onAccepted: {
                                    Network.connectWifi(rowRect.modelData.ssid, text)
                                    text = ""
                                    root.passwordFor = ""
                                }
                            }
                        }

                        Rectangle {
                            width: 64
                            height: 30
                            radius: 8
                            color: Theme.accent

                            Text {
                                anchors.centerIn: parent
                                text: "Join"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSmall
                                font.weight: Font.DemiBold
                                color: Theme.accentText
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Network.connectWifi(rowRect.modelData.ssid, pwInput.text)
                                    pwInput.text = ""
                                    root.passwordFor = ""
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
