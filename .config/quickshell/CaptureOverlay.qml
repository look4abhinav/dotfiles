import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    readonly property var mon: Capture.monitorFor(root.screen ? root.screen.name : "")
    readonly property real ox: root.mon.x || 0
    readonly property real oy: root.mon.y || 0

    property bool dragging: false
    property real startX: 0
    property real startY: 0
    property real curX: 0
    property real curY: 0
    property var hoveredWin: null

    readonly property real selX: {
        if (Capture.mode === "screen") return 0
        if (Capture.mode === "window" && root.hoveredWin) return root.hoveredWin.x - root.ox
        return Math.min(root.startX, root.curX)
    }
    readonly property real selY: {
        if (Capture.mode === "screen") return 0
        if (Capture.mode === "window" && root.hoveredWin) return root.hoveredWin.y - root.oy
        return Math.min(root.startY, root.curY)
    }
    readonly property real selW: {
        if (Capture.mode === "screen") return root.width
        if (Capture.mode === "window" && root.hoveredWin) return root.hoveredWin.w
        return Math.abs(root.curX - root.startX)
    }
    readonly property real selH: {
        if (Capture.mode === "screen") return root.height
        if (Capture.mode === "window" && root.hoveredWin) return root.hoveredWin.h
        return Math.abs(root.curY - root.startY)
    }
    readonly property bool hasSelection: {
        if (Capture.mode === "screen") return true
        if (Capture.mode === "window") return root.hoveredWin !== null
        return root.dragging && root.selW >= 4 && root.selH >= 4
    }

    readonly property color shade: Qt.rgba(0, 0, 0, 0.45)

    visible: Capture.open
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "lean-capture"

    function resetDrag(): void {
        root.dragging = false
        root.startX = 0
        root.startY = 0
        root.curX = 0
        root.curY = 0
        root.hoveredWin = null
    }

    function updateHoveredWindow(lx: real, ly: real): void {
        const gx = lx + root.ox
        const gy = ly + root.oy
        let match = null
        for (const w of Capture.windows) {
            if (gx >= w.x && gx <= w.x + w.w && gy >= w.y && gy <= w.y + w.h) {
                match = w
                break
            }
        }
        root.hoveredWin = match
    }

    onVisibleChanged: {
        if (root.visible) {
            root.resetDrag()
            keyCatcher.forceActiveFocus()
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: Capture.cancel()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_1) Capture.mode = "region"
            else if (event.key === Qt.Key_2) Capture.mode = "window"
            else if (event.key === Qt.Key_3) Capture.mode = "screen"
            else if (event.key === Qt.Key_S) Capture.destination = "save"
            else if (event.key === Qt.Key_E) Capture.destination = "edit"
            else if (event.key === Qt.Key_T) Capture.destination = "text"
            else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && Capture.mode === "screen")
                Capture.finish(root.ox, root.oy, root.width, root.height)
        }
    }

    Rectangle {
        visible: !root.hasSelection
        anchors.fill: parent
        color: root.shade
    }

    Rectangle {
        visible: root.hasSelection
        x: 0; y: 0; width: parent.width; height: Math.max(0, root.selY)
        color: root.shade
    }
    Rectangle {
        visible: root.hasSelection
        x: 0; y: root.selY + root.selH; width: parent.width; height: Math.max(0, parent.height - (root.selY + root.selH))
        color: root.shade
    }
    Rectangle {
        visible: root.hasSelection
        x: 0; y: root.selY; width: Math.max(0, root.selX); height: root.selH
        color: root.shade
    }
    Rectangle {
        visible: root.hasSelection
        x: root.selX + root.selW; y: root.selY; width: Math.max(0, parent.width - (root.selX + root.selW)); height: root.selH
        color: root.shade
    }

    Rectangle {
        visible: root.hasSelection
        x: root.selX
        y: root.selY
        width: root.selW
        height: root.selH
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
    }

    Rectangle {
        visible: root.hasSelection
        x: Math.max(8, Math.min(root.width - width - 8, root.selX))
        y: root.selY >= 34 ? root.selY - 28 : Math.min(root.height - 32, root.selY + 8)
        width: dimText.implicitWidth + 16
        height: 22
        radius: 6
        color: Qt.rgba(0, 0, 0, 0.78)
        border.width: 1
        border.color: Theme.rim

        Text {
            id: dimText
            anchors.centerIn: parent
            text: Capture.mode === "window" && root.hoveredWin
                ? `${Math.round(root.selW)}x${Math.round(root.selH)}  ${root.hoveredWin.title}`
                : `${Math.round(root.selW)}x${Math.round(root.selH)}`
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontLabel
            color: Theme.text
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Capture.mode === "region" ? Qt.CrossCursor : Qt.PointingHandCursor

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                Capture.cancel()
                return
            }
            if (Capture.mode === "region") {
                root.dragging = true
                root.startX = mouse.x
                root.startY = mouse.y
                root.curX = mouse.x
                root.curY = mouse.y
            } else if (Capture.mode === "window") {
                root.updateHoveredWindow(mouse.x, mouse.y)
                if (root.hoveredWin)
                    Capture.finish(root.hoveredWin.x, root.hoveredWin.y, root.hoveredWin.w, root.hoveredWin.h)
            } else {
                Capture.finish(root.ox, root.oy, root.width, root.height)
            }
        }

        onPositionChanged: mouse => {
            if (Capture.mode === "region" && root.dragging) {
                root.curX = mouse.x
                root.curY = mouse.y
            } else if (Capture.mode === "window") {
                root.updateHoveredWindow(mouse.x, mouse.y)
            }
        }

        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton || Capture.mode !== "region" || !root.dragging)
                return
            root.dragging = false
            const x = Math.min(root.startX, mouse.x) + root.ox
            const y = Math.min(root.startY, mouse.y) + root.oy
            const w = Math.abs(mouse.x - root.startX)
            const h = Math.abs(mouse.y - root.startY)
            Capture.finish(x, y, w, h)
        }
    }

    Rectangle {
        id: toolbar
        anchors.horizontalCenter: parent.horizontalCenter
        y: (root.hasSelection && root.selY + root.selH > root.height - 96 && root.selY > 88) ? 24 : root.height - height - 28
        implicitWidth: barRow.implicitWidth + 18
        width: implicitWidth
        height: 44
        radius: 22
        color: Qt.rgba(Theme.island.r, Theme.island.g, Theme.island.b, 0.9)
        border.width: 1
        border.color: Theme.rim

        MouseArea { anchors.fill: parent }

        Row {
            id: barRow
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: [
                    { id: "region", icon: "󰩭", label: "Region" },
                    { id: "window", icon: "󰖯", label: "Window" },
                    { id: "screen", icon: "󰹑", label: "Screen" }
                ]

                Rectangle {
                    id: mPill
                    required property var modelData
                    readonly property bool active: Capture.mode === mPill.modelData.id
                    width: mRow.implicitWidth + 18
                    height: 30
                    radius: 15
                    color: active ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.25) : (mMouse.containsMouse ? Theme.rowHover : "transparent")

                    Row {
                        id: mRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            text: mPill.modelData.icon
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            color: mPill.active ? Theme.accent : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: mPill.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSmall
                            font.weight: mPill.active ? Font.DemiBold : Font.Normal
                            color: mPill.active ? Theme.text : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: mMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Capture.mode = mPill.modelData.id
                    }
                }
            }

            Rectangle {
                width: 1
                height: 20
                color: Theme.rim
                anchors.verticalCenter: parent.verticalCenter
            }

            Repeater {
                model: [
                    { id: "save", icon: "󰆏", label: "Save" },
                    { id: "edit", icon: "󰏫", label: "Annotate" },
                    { id: "text", icon: "󰗊", label: "OCR" }
                ]

                Rectangle {
                    id: dPill
                    required property var modelData
                    readonly property bool active: Capture.destination === dPill.modelData.id
                    width: dRow.implicitWidth + 18
                    height: 30
                    radius: 15
                    color: active ? Qt.rgba(Theme.good.r, Theme.good.g, Theme.good.b, 0.22) : (dMouse.containsMouse ? Theme.rowHover : "transparent")

                    Row {
                        id: dRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            text: dPill.modelData.icon
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            color: dPill.active ? Theme.good : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: dPill.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSmall
                            font.weight: dPill.active ? Font.DemiBold : Font.Normal
                            color: dPill.active ? Theme.text : Theme.muted
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: dMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Capture.destination = dPill.modelData.id
                    }
                }
            }

            Rectangle {
                width: 1
                height: 20
                color: Theme.rim
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                width: 30
                height: 30
                radius: 15
                color: cMouse.containsMouse ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.25) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    font.family: Theme.fontMono
                    font.pixelSize: 14
                    color: cMouse.containsMouse ? Theme.bad : Theme.muted
                }

                MouseArea {
                    id: cMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Capture.cancel()
                }
            }
        }
    }
}
