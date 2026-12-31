pragma ComponentBehavior: Bound
//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Services.UPower
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property bool liveGreetd: Greetd.available
    readonly property string fontSans: "Inter"
    readonly property string fontMono: "JetBrainsMono Nerd Font Mono"

    readonly property color bgTop: "#1d2026"
    readonly property color bgMid: "#111317"
    readonly property color bgBottom: "#0a0b0e"
    readonly property color cardFill: Qt.rgba(22 / 255, 24 / 255, 29 / 255, 0.76)
    readonly property color cardRim: Qt.rgba(1, 1, 1, 0.11)
    readonly property color cardSheen: Qt.rgba(1, 1, 1, 0.18)
    readonly property color fieldFill: Qt.rgba(1, 1, 1, 0.05)
    readonly property color fieldFocus: Qt.rgba(1, 1, 1, 0.22)
    readonly property color textMain: "#f0f2f5"
    readonly property color textMuted: "#828894"
    readonly property color textDim: "#5d636e"
    readonly property color goodColor: "#32d74b"
    readonly property color warnColor: "#ffd60a"
    readonly property color badColor: "#ff453a"

    readonly property var sessions: [
        {
            name: "Hyprland",
            cmd: ["/usr/bin/start-hyprland"]
        }
    ]

    property string hostname: "pc"
    property string username: "abhinav"
    property bool editingUser: false
    property int sessionIndex: 0
    property string passwordText: ""
    property bool revealPassword: false
    property bool busy: false
    property string statusText: ""
    property bool statusError: false
    property int shakeToken: 0

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: root.battery !== null && root.battery.isLaptopBattery
    readonly property int batteryPct: root.hasBattery ? Math.max(0, Math.min(100, Math.round(root.battery.percentage * 100))) : 0
    readonly property bool batteryCharging: root.hasBattery && (root.battery.state === UPowerDeviceState.Charging || root.battery.state === UPowerDeviceState.PendingCharge || root.battery.state === UPowerDeviceState.FullyCharged)
    readonly property color batteryColor: {
        if (!root.hasBattery) return root.textMuted
        if (root.batteryCharging) return root.goodColor
        if (root.batteryPct <= 15) return root.badColor
        if (root.batteryPct <= 35) return root.warnColor
        return root.goodColor
    }
    readonly property string batteryIcon: {
        if (root.batteryCharging) return "󰂄"
        if (root.batteryPct <= 15) return "󰁺"
        if (root.batteryPct <= 35) return "󰁼"
        if (root.batteryPct <= 60) return "󰁾"
        if (root.batteryPct <= 85) return "󰂀"
        return "󰁹"
    }

    FileView {
        path: "/etc/hostname"
        printErrors: false
        onLoaded: {
            const h = text().trim()
            if (h !== "") root.hostname = h
        }
    }

    FileView {
        path: "/etc/passwd"
        printErrors: false
        onLoaded: {
            const envUser = Quickshell.env("USER") || ""
            if (envUser !== "" && envUser !== "greeter" && envUser !== "root") {
                root.username = envUser
                return
            }
            const lines = text().split("\n")
            for (const line of lines) {
                const parts = line.split(":")
                if (parts.length < 7) continue
                const uid = Number(parts[2])
                const shell = parts[6]
                if (uid >= 1000 && uid < 65000 && !shell.endsWith("nologin") && !shell.endsWith("false")) {
                    root.username = parts[0]
                    return
                }
            }
        }
    }

    Timer {
        id: previewTimer
        interval: 380
        onTriggered: {
            root.busy = false
            if (root.passwordText === "bad") {
                root.fail("Incorrect password (preview)")
            } else {
                root.statusError = false
                root.statusText = `Preview: would launch ${root.sessions[root.sessionIndex].name}`
            }
            root.passwordText = ""
        }
    }

    Connections {
        target: Greetd

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (!root.liveGreetd) return
            if (responseRequired) {
                Greetd.respond(root.passwordText)
                root.passwordText = ""
            } else if (message !== "") {
                root.statusError = error
                root.statusText = message
            }
        }

        function onAuthFailure(message: string): void {
            root.fail(message !== "" ? message : "Incorrect password")
            if (root.liveGreetd)
                Greetd.cancelSession()
        }

        function onError(message: string): void {
            root.fail(message !== "" ? message : "Authentication error")
            if (root.liveGreetd)
                Greetd.cancelSession()
        }

        function onReadyToLaunch(): void {
            root.statusError = false
            root.statusText = "Starting session..."
            Greetd.launch(root.sessions[root.sessionIndex].cmd)
        }
    }

    function fail(msg: string): void {
        root.busy = false
        root.statusError = true
        root.statusText = msg
        root.passwordText = ""
        root.shakeToken += 1
    }

    function submit(): void {
        if (root.busy) return
        const user = root.username.trim()
        if (user === "") {
            root.fail("Enter a username")
            return
        }
        root.statusText = ""
        root.statusError = false
        root.busy = true
        if (root.liveGreetd) {
            Greetd.createSession(user)
            return
        }
        previewTimer.restart()
    }

    function handleEscape(): void {
        if (root.editingUser) {
            root.editingUser = false
            return
        }
        if (!root.liveGreetd)
            Qt.quit()
    }

    function powerAction(action: string): void {
        if (!root.liveGreetd) {
            root.statusError = false
            root.statusText = `Preview: systemctl ${action}`
            return
        }
        Quickshell.execDetached(["systemctl", action])
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: win.modelData

            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: root.bgBottom
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "gunmetal-greeter"

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.bgTop }
                    GradientStop { position: 0.45; color: root.bgMid }
                    GradientStop { position: 1.0; color: root.bgBottom }
                }
            }

            // Soft overhead neutral light pool matching the gunmetal GRUB theme.
            Rectangle {
                width: Math.min(parent.width * 0.92, 1180)
                height: Math.min(parent.height * 0.72, 760)
                radius: width / 2
                anchors.horizontalCenter: parent.horizontalCenter
                y: -height * 0.44
                opacity: 0.24
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#58606d" }
                    GradientStop { position: 0.55; color: "#23272f" }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            Shortcut {
                sequences: ["Escape"]
                context: Qt.WindowShortcut
                onActivated: {
                    if (root.editingUser) {
                        root.editingUser = false
                        pwInput.forceActiveFocus()
                    } else {
                        root.handleEscape()
                    }
                }
            }

            // Top bar metadata
            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 28
                height: 28

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: root.textMuted
                        opacity: 0.75
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: root.hostname
                        font.family: root.fontMono
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: root.textMuted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Row {
                    visible: root.hasBattery
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7

                    Item {
                        width: 22
                        height: 22
                        anchors.verticalCenter: parent.verticalCenter

                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer

                            ShapePath {
                                strokeWidth: 2.2
                                strokeColor: Qt.rgba(1, 1, 1, 0.14)
                                fillColor: "transparent"
                                PathAngleArc {
                                    centerX: 11; centerY: 11; radiusX: 9.5; radiusY: 9.5
                                    startAngle: -90; sweepAngle: 360
                                }
                            }

                            ShapePath {
                                strokeWidth: 2.2
                                strokeColor: root.batteryColor
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                PathAngleArc {
                                    centerX: 11; centerY: 11; radiusX: 9.5; radiusY: 9.5
                                    startAngle: -90
                                    sweepAngle: root.batteryPct <= 0 ? 0 : Math.max(4, 360 * root.batteryPct / 100)
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: root.batteryIcon
                            font.family: root.fontMono
                            font.pixelSize: 11
                            color: root.batteryColor
                        }
                    }

                    Text {
                        text: `${root.batteryPct}%`
                        font.family: root.fontMono
                        font.pixelSize: 12
                        color: root.textMuted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Center hero clock + glass card
            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -18
                spacing: 28

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: clock.date.toLocaleTimeString(Qt.locale(), "HH:mm")
                        font.family: root.fontSans
                        font.pixelSize: 68
                        font.weight: Font.DemiBold
                        font.letterSpacing: -2
                        color: root.textMain
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: clock.date.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
                        font.family: root.fontSans
                        font.pixelSize: 15
                        font.weight: Font.Normal
                        color: root.textMuted
                    }
                }

                Item {
                    id: cardWrap
                    width: 364
                    height: card.height
                    anchors.horizontalCenter: parent.horizontalCenter

                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: cardWrap; property: "anchors.horizontalCenterOffset"; to: -10; duration: 45; easing.type: Easing.OutQuad }
                        NumberAnimation { target: cardWrap; property: "anchors.horizontalCenterOffset"; to: 10; duration: 70; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: cardWrap; property: "anchors.horizontalCenterOffset"; to: -6; duration: 60; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: cardWrap; property: "anchors.horizontalCenterOffset"; to: 6; duration: 55; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: cardWrap; property: "anchors.horizontalCenterOffset"; to: 0; duration: 45; easing.type: Easing.OutQuad }
                    }

                    Connections {
                        target: root
                        function onShakeTokenChanged(): void {
                            if (root.shakeToken > 0) {
                                shakeAnim.restart()
                                pwInput.forceActiveFocus()
                            }
                        }
                    }

                    // Layered ambient shadow
                    Rectangle {
                        anchors.fill: card
                        anchors.topMargin: 18
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        anchors.bottomMargin: -14
                        radius: 26
                        color: Qt.rgba(0, 0, 0, 0.44)
                    }

                    Rectangle {
                        anchors.fill: card
                        anchors.topMargin: 8
                        anchors.leftMargin: 4
                        anchors.rightMargin: 4
                        anchors.bottomMargin: -6
                        radius: 24
                        color: Qt.rgba(0, 0, 0, 0.34)
                    }

                    Rectangle {
                        id: card
                        width: 364
                        height: cardCol.implicitHeight + 52
                        radius: 24
                        color: root.cardFill
                        border.width: 1
                        border.color: root.cardRim
                        clip: true

                        // Subtle top specular glass sheen
                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 1
                            anchors.topMargin: 1
                            anchors.leftMargin: 24
                            anchors.rightMargin: 24
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 0.5; color: root.cardSheen }
                                GradientStop { position: 1.0; color: "transparent" }
                            }
                        }

                        Column {
                            id: cardCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 26
                            spacing: 16

                            // Avatar
                            Rectangle {
                                width: 58
                                height: 58
                                radius: 29
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: Qt.rgba(1, 1, 1, 0.06)
                                border.width: 1.5
                                border.color: root.busy
                                    ? Qt.rgba(1, 1, 1, 0.48)
                                    : (root.statusError ? root.badColor : Qt.rgba(1, 1, 1, 0.14))
                                Behavior on border.color { ColorAnimation { duration: 180 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: root.username.trim() !== "" ? root.username.trim().charAt(0).toUpperCase() : "?"
                                    font.family: root.fontSans
                                    font.pixelSize: 22
                                    font.weight: Font.DemiBold
                                    color: root.textMain
                                }
                            }

                            // Username (click to switch user)
                            Item {
                                width: parent.width
                                height: 28

                                Text {
                                    visible: !root.editingUser
                                    anchors.centerIn: parent
                                    text: root.username
                                    font.family: root.fontSans
                                    font.pixelSize: 17
                                    font.weight: Font.DemiBold
                                    color: userHover.containsMouse ? "#ffffff" : root.textMain

                                    MouseArea {
                                        id: userHover
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.editingUser = true
                                            userInput.forceActiveFocus()
                                            userInput.selectAll()
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: root.editingUser
                                    anchors.centerIn: parent
                                    width: 196
                                    height: 30
                                    radius: 9
                                    color: root.fieldFill
                                    border.width: 1
                                    border.color: root.fieldFocus

                                    TextInput {
                                        id: userInput
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        font.family: root.fontSans
                                        font.pixelSize: 14
                                        color: root.textMain
                                        text: root.username
                                        onTextEdited: root.username = text
                                        onAccepted: {
                                            root.editingUser = false
                                            pwInput.forceActiveFocus()
                                        }
                                        Keys.onEscapePressed: {
                                            root.editingUser = false
                                            pwInput.forceActiveFocus()
                                        }
                                    }
                                }
                            }

                            // Password input
                            Rectangle {
                                width: parent.width
                                height: 46
                                radius: 13
                                color: root.fieldFill
                                border.width: 1
                                border.color: root.statusError
                                    ? root.badColor
                                    : (pwInput.activeFocus ? root.fieldFocus : Qt.rgba(1, 1, 1, 0.08))
                                Behavior on border.color { ColorAnimation { duration: 140 } }

                                Text {
                                    id: lockIcon
                                    anchors.left: parent.left
                                    anchors.leftMargin: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 18
                                    height: 18
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: "󰌾"
                                    font.family: root.fontMono
                                    font.pixelSize: 14
                                    color: pwInput.activeFocus ? root.textMain : root.textDim
                                }

                                TextInput {
                                    id: pwInput
                                    anchors.left: lockIcon.right
                                    anchors.leftMargin: 8
                                    anchors.right: eyeBtn.left
                                    anchors.rightMargin: 4
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    verticalAlignment: Text.AlignVCenter
                                    echoMode: root.revealPassword ? TextInput.Normal : TextInput.Password
                                    passwordCharacter: "•"
                                    font.family: root.fontSans
                                    font.pixelSize: 14
                                    color: root.textMain
                                    enabled: !root.busy
                                    clip: true
                                    text: root.passwordText
                                    focus: true
                                    onTextEdited: {
                                        root.passwordText = text
                                        if (root.statusError) {
                                            root.statusError = false
                                            root.statusText = ""
                                        }
                                    }
                                    Keys.onEscapePressed: root.handleEscape()
                                    onAccepted: root.submit()
                                    Component.onCompleted: forceActiveFocus()
                                }

                                Text {
                                    visible: pwInput.text === ""
                                    anchors.left: pwInput.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.busy ? "Authenticating..." : "Password"
                                    font.family: root.fontSans
                                    font.pixelSize: 14
                                    color: root.textDim
                                }

                                Rectangle {
                                    id: eyeBtn
                                    anchors.right: submitBtn.left
                                    anchors.rightMargin: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 28
                                    height: 28
                                    radius: 9
                                    color: eyeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        text: root.revealPassword ? "󰈉" : "󰈈"
                                        font.family: root.fontMono
                                        font.pixelSize: 14
                                        color: eyeMouse.containsMouse ? root.textMain : root.textDim
                                    }

                                    MouseArea {
                                        id: eyeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.revealPassword = !root.revealPassword
                                    }
                                }

                                Rectangle {
                                    id: submitBtn
                                    anchors.right: parent.right
                                    anchors.rightMargin: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 32
                                    height: 32
                                    radius: 9
                                    color: submitMouse.containsMouse
                                        ? Qt.rgba(1, 1, 1, 0.22)
                                        : Qt.rgba(1, 1, 1, 0.12)
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        text: root.busy ? "󰔟" : "󰁔"
                                        font.family: root.fontMono
                                        font.pixelSize: 14
                                        color: root.textMain
                                    }

                                    MouseArea {
                                        id: submitMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !root.busy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.submit()
                                    }
                                }
                            }

                            Text {
                                visible: root.statusText !== ""
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: root.statusText
                                font.family: root.fontSans
                                font.pixelSize: 12
                                color: root.statusError ? root.badColor : root.textMuted
                            }

                            Rectangle {
                                visible: root.sessions.length > 1
                                width: parent.width
                                height: 1
                                color: Qt.rgba(1, 1, 1, 0.06)
                            }

                            // Session selector pills
                            Row {
                                visible: root.sessions.length > 1
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 6

                                Repeater {
                                    model: root.sessions

                                    Rectangle {
                                        id: sessPill
                                        required property var modelData
                                        required property int index
                                        readonly property bool active: sessPill.index === root.sessionIndex
                                        width: sessText.implicitWidth + 24
                                        height: 28
                                        radius: 14
                                        color: sessPill.active
                                            ? Qt.rgba(1, 1, 1, 0.12)
                                            : (sessMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                                        border.width: 1
                                        border.color: sessPill.active ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                                        Behavior on color { ColorAnimation { duration: 130 } }

                                        Text {
                                            id: sessText
                                            anchors.centerIn: parent
                                            text: sessPill.modelData.name
                                            font.family: root.fontSans
                                            font.pixelSize: 12
                                            font.weight: sessPill.active ? Font.Medium : Font.Normal
                                            color: sessPill.active ? root.textMain : root.textMuted
                                        }

                                        MouseArea {
                                            id: sessMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.sessionIndex = sessPill.index
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Bottom power controls
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 32
                spacing: 10

                Repeater {
                    model: [
                        { label: "Suspend", icon: "󰤄", action: "suspend", danger: false },
                        { label: "Reboot", icon: "󰜉", action: "reboot", danger: false },
                        { label: "Power off", icon: "󰐥", action: "poweroff", danger: true }
                    ]

                    Rectangle {
                        id: pwrBtn
                        required property var modelData
                        width: pwrRow.implicitWidth + 24
                        height: 34
                        radius: 17
                        color: pwrMouse.containsMouse
                            ? (pwrBtn.modelData.danger ? Qt.rgba(root.badColor.r, root.badColor.g, root.badColor.b, 0.22) : Qt.rgba(1, 1, 1, 0.10))
                            : Qt.rgba(1, 1, 1, 0.04)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.07)
                        Behavior on color { ColorAnimation { duration: 130 } }

                        Row {
                            id: pwrRow
                            anchors.centerIn: parent
                            spacing: 7

                            Text {
                                width: 14
                                height: 14
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: pwrBtn.modelData.icon
                                font.family: root.fontMono
                                font.pixelSize: 13
                                color: pwrBtn.modelData.danger
                                    ? root.badColor
                                    : (pwrMouse.containsMouse ? root.textMain : root.textMuted)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: pwrBtn.modelData.label
                                font.family: root.fontSans
                                font.pixelSize: 12
                                color: pwrMouse.containsMouse ? root.textMain : root.textMuted
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: pwrMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.powerAction(pwrBtn.modelData.action)
                        }
                    }
                }
            }

            Rectangle {
                visible: !root.liveGreetd
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 20
                width: previewRow.implicitWidth + 20
                height: 28
                radius: 14
                color: closePreviewMouse.containsMouse ? Qt.rgba(root.badColor.r, root.badColor.g, root.badColor.b, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.10)

                Row {
                    id: previewRow
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "Preview - type \"bad\" for error  |"
                        font.family: root.fontMono
                        font.pixelSize: 11
                        color: root.textMuted
                    }

                    Text {
                        text: "Close (Esc)"
                        font.family: root.fontMono
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: closePreviewMouse.containsMouse ? root.badColor : root.textMain
                    }
                }

                MouseArea {
                    id: closePreviewMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Qt.quit()
                }
            }
        }
    }
}
