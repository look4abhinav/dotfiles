import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool open: false
    property string query: ""
    property int selected: 0

    signal actionRequested(string action)

    readonly property var quickActions: [
        { kind: "action", id: "clipboard", name: "Clipboard history", keywords: "clipboard paste copy history", icon: "󰅍" },
        { kind: "action", id: "captureRegion", name: "Screenshot: Region", keywords: "screenshot capture region snip", icon: "󰩭" },
        { kind: "action", id: "captureWindow", name: "Screenshot: Window", keywords: "screenshot capture window", icon: "󰖯" },
        { kind: "action", id: "captureScreen", name: "Screenshot: Full screen", keywords: "screenshot capture screen monitor", icon: "󰹑" },
        { kind: "action", id: "captureEdit", name: "Screenshot: Annotate", keywords: "screenshot capture edit satty annotate", icon: "󰏫" },
        { kind: "action", id: "captureText", name: "Screenshot: Copy text (OCR)", keywords: "screenshot ocr text tesseract read", icon: "󰗊" },
        { kind: "action", id: "picker", name: "Color picker", keywords: "color colour picker hex hyprpicker", icon: "󰈊" }
    ]

    readonly property var results: {
        const q = root.query.trim().toLowerCase()
        const actions = q === ""
            ? []
            : root.quickActions.filter(a => a.name.toLowerCase().includes(q) || a.keywords.includes(q))
        const all = DesktopEntries.applications.values.filter(e => !e.noDisplay)
        const apps = (q === ""
            ? all
            : all.filter(e => (e.name || "").toLowerCase().includes(q)
                || (e.comment || "").toLowerCase().includes(q)))
            .sort((a, b) => (a.name || "").localeCompare(b.name || ""))
            .map(e => ({ kind: "app", name: e.name || "", icon: "󰀻", entry: e }))
        return actions.concat(apps).slice(0, 8)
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
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.34)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "lean-launcher"

    function launchSelected(): void {
        const item = root.results[root.selected]
        if (!item) return
        root.open = false
        if (item.kind === "action")
            root.actionRequested(item.id)
        else if (item.entry)
            item.entry.execute()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.open = false
    }

    Rectangle {
        width: 520
        implicitHeight: col.implicitHeight + 24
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
            anchors.margins: 12
            spacing: 8

            Rectangle {
                width: parent.width
                height: 42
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
                    font.pixelSize: Theme.fontLarge
                    color: Theme.text
                    clip: true
                    text: root.query
                    onTextChanged: {
                        root.query = text
                        root.selected = 0
                    }
                    Keys.onEscapePressed: root.open = false
                    Keys.onReturnPressed: root.launchSelected()
                    Keys.onDownPressed: root.selected = Math.min(root.results.length - 1, root.selected + 1)
                    Keys.onUpPressed: root.selected = Math.max(0, root.selected - 1)
                }

                Text {
                    visible: input.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    text: "Search apps, clipboard, screenshot..."
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontLarge
                    color: Theme.muted
                }
            }

            Repeater {
                model: root.results

                Rectangle {
                    id: itemRow
                    required property var modelData
                    required property int index
                    width: col.width
                    height: 38
                    radius: 10
                    color: itemRow.index === root.selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) : "transparent"

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        spacing: 10

                        Text {
                            width: 16
                            height: 16
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: itemRow.modelData.icon || "󰀻"
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            color: itemRow.modelData.kind === "action" ? Theme.accent : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            width: parent.width - 26
                            elide: Text.ElideRight
                            text: itemRow.modelData.name || ""
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontRegular
                            font.weight: itemRow.index === root.selected ? Font.DemiBold : Font.Normal
                            color: itemRow.index === root.selected ? Theme.text : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selected = itemRow.index
                        onClicked: {
                            root.selected = itemRow.index
                            root.launchSelected()
                        }
                    }
                }
            }
        }
    }
}
