import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool open: false
    property string query: ""
    property int selected: 0

    readonly property var filtered: {
        const q = root.query.trim().toLowerCase()
        if (q === "") return Clipboard.items
        return Clipboard.items.filter(item => {
            if (item.type === "image")
                return "image screenshot png".includes(q)
            return (item.text || "").toLowerCase().includes(q)
        })
    }

    onOpenChanged: {
        if (root.open) {
            root.query = ""
            root.selected = 0
            input.forceActiveFocus()
        }
    }

    visible: root.open
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.34)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "lean-clipboard"

    function acceptSelected(): void {
        const entry = root.filtered[root.selected]
        if (!entry) return
        root.open = false
        Clipboard.copyItem(entry)
    }

    function deleteSelected(): void {
        const entry = root.filtered[root.selected]
        if (!entry) return
        Clipboard.removeItem(entry)
        root.selected = Math.max(0, Math.min(root.selected, root.filtered.length - 1))
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.open = false
    }

    Rectangle {
        width: 560
        implicitHeight: Math.min(560, col.implicitHeight + 28)
        height: implicitHeight
        anchors.centerIn: parent
        radius: 18
        color: Theme.island
        border.width: 1
        border.color: Theme.rim

        MouseArea { anchors.fill: parent }

        Column {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            Item {
                width: parent.width
                height: 28

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Text {
                        text: "󰅍"
                        font.family: Theme.fontMono
                        font.pixelSize: 15
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Clipboard"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLarge
                        font.weight: Font.DemiBold
                        color: Theme.text
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: `${root.filtered.length}`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSmall
                        color: Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Rectangle {
                    visible: Clipboard.items.length > 0
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: clearLabel.implicitWidth + 18
                    height: 24
                    radius: 12
                    color: clearMouse.containsMouse ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.22) : Theme.rowFill

                    Text {
                        id: clearLabel
                        anchors.centerIn: parent
                        text: "Clear"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSmall
                        color: clearMouse.containsMouse ? Theme.bad : Theme.muted
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Clipboard.clear()
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 40
                radius: 11
                color: Theme.rowFill
                border.width: 1
                border.color: Theme.border

                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: Text.AlignVCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontRegular
                    color: Theme.text
                    clip: true
                    text: root.query
                    onTextChanged: {
                        root.query = text
                        root.selected = 0
                    }
                    Keys.onEscapePressed: root.open = false
                    Keys.onReturnPressed: root.acceptSelected()
                    Keys.onDeletePressed: {
                        if (input.text === "")
                            root.deleteSelected()
                    }
                    Keys.onDownPressed: {
                        if (root.filtered.length > 0) {
                            root.selected = Math.min(root.filtered.length - 1, root.selected + 1)
                            list.positionViewAtIndex(root.selected, ListView.Contain)
                        }
                    }
                    Keys.onUpPressed: {
                        if (root.filtered.length > 0) {
                            root.selected = Math.max(0, root.selected - 1)
                            list.positionViewAtIndex(root.selected, ListView.Contain)
                        }
                    }
                }

                Text {
                    visible: input.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    text: "Filter clipboard history..."
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontRegular
                    color: Theme.muted
                }
            }

            Text {
                visible: root.filtered.length === 0
                width: parent.width
                height: 92
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: Clipboard.items.length === 0 ? "Clipboard history is empty" : "No matching entries"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontRegular
                color: Theme.muted
            }

            ListView {
                id: list
                visible: root.filtered.length > 0
                width: parent.width
                height: Math.min(390, contentHeight)
                clip: true
                spacing: 4
                model: root.filtered

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isImage: row.modelData.type === "image"
                    readonly property bool active: row.index === root.selected

                    width: list.width
                    height: row.isImage ? 64 : 46
                    radius: 10
                    color: row.active
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
                        : (rowMouse.containsMouse ? Theme.rowHover : Theme.rowFill)
                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selected = row.index
                        onClicked: {
                            root.selected = row.index
                            root.acceptSelected()
                        }
                    }

                    Rectangle {
                        id: thumbBox
                        visible: row.isImage
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 78
                        height: 48
                        radius: 6
                        color: Theme.surface
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: row.isImage ? `file://${row.modelData.path}` : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }
                    }

                    Text {
                        id: glyph
                        visible: !row.isImage
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "󰅍"
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                        color: row.active ? Theme.accent : Theme.muted
                    }

                    Column {
                        anchors.left: row.isImage ? thumbBox.right : glyph.right
                        anchors.leftMargin: 10
                        anchors.right: meta.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: row.isImage ? "Image" : Clipboard.previewOf(row.modelData)
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.WrapAnywhere
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSmall
                            font.weight: row.active ? Font.DemiBold : Font.Normal
                            color: row.active ? Theme.text : Theme.text
                        }

                        Text {
                            visible: row.isImage
                            width: parent.width
                            text: Clipboard.formatSize(row.modelData.size || 0)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontLabel
                            color: Theme.muted
                        }
                    }

                    Row {
                        id: meta
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            text: Clipboard.formatTime(row.modelData.ts || Date.now())
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontLabel
                            color: Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Rectangle {
                            width: 22
                            height: 22
                            radius: 11
                            color: delMouse.containsMouse ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.25) : "transparent"
                            opacity: rowMouse.containsMouse || row.active ? 1 : 0.35

                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                                color: delMouse.containsMouse ? Theme.bad : Theme.muted
                            }

                            MouseArea {
                                id: delMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Clipboard.removeItem(row.modelData)
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Enter copy   Del remove (empty search)   Esc close"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontLabel
                color: Theme.muted
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
