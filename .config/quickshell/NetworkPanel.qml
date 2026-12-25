import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Wayland
import QtQuick

// Native Wi-Fi popup anchored under the Network pill.
PanelWindow {
    id: root

    required property Item owner

    readonly property color panelBgTop: Qt.rgba(0.075, 0.09, 0.13, 0.94)
    readonly property color panelBgBottom: Qt.rgba(0.045, 0.055, 0.08, 0.94)
    readonly property color panelBorder: Qt.rgba(0.2, 0.8, 1.0, 0.36)
    readonly property color rowBg: Qt.rgba(1, 1, 1, 0.035)
    readonly property color rowHover: Qt.rgba(1, 1, 1, 0.075)
    readonly property color textMuted: Qt.rgba(0.8, 0.84, 0.96, 0.56)
    readonly property color textDim: Qt.rgba(0.8, 0.84, 0.96, 0.38)
    readonly property color badText: "#ff9a94"

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) || null
    readonly property bool wiredConnected: wired ? wired.connected : false
    readonly property bool wifiReady: root.wifi !== null && Networking.wifiHardwareEnabled && Networking.wifiEnabled
    readonly property bool opened: PanelState.isOpen("wifi", root.owner)

    readonly property var networks: {
        const device = root.wifi;
        if (!device)
            return [];
        const raw = device.networks.values.filter(n => n && n.name && n.name.length > 0);
        const byName = new Map();
        for (const net of raw) {
            const previous = byName.get(net.name);
            if (!previous) {
                byName.set(net.name, net);
                continue;
            }
            const better = (net.connected && !previous.connected)
                || (net.connected === previous.connected && net.known && !previous.known)
                || (net.connected === previous.connected && net.known === previous.known
                    && net.signalStrength > previous.signalStrength);
            if (better)
                byName.set(net.name, net);
        }
        return Array.from(byName.values()).sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            if (b.signalStrength !== a.signalStrength)
                return b.signalStrength - a.signalStrength;
            return a.name.localeCompare(b.name);
        });
    }
    readonly property var connectedNet: root.networks.find(n => n.connected) || null
    readonly property bool wifiConnected: root.connectedNet !== null
        || (root.wifi !== null && root.wifi.connected)

    property var promptNetwork: null
    property string promptError: ""
    property bool showPassword: false
    property var forgetNetwork: null
    property string pendingPskSsid: ""
    property string noticeText: ""
    property string noticeKind: "error"
    property bool startedScan: false

    readonly property var grabWindows: {
        const windows = [root];
        const bar = root.owner ? root.owner.QsWindow.window : null;
        if (bar)
            windows.push(bar);
        return windows;
    }

    readonly property bool viewingList: root.promptNetwork === null && root.forgetNetwork === null
    readonly property bool showList: root.viewingList && root.wifiReady && root.networks.length > 0
    readonly property bool showEmpty: root.viewingList && !root.showList

    readonly property string headerSubtitle: {
        if (!root.wifi)
            return "No Wi-Fi adapter";
        if (!Networking.wifiHardwareEnabled)
            return "Blocked by hardware switch";
        if (!Networking.wifiEnabled)
            return root.wiredConnected ? "Off · Ethernet connected" : "Off";
        const connecting = root.networks.find(n => n.state === ConnectionState.Connecting);
        if (connecting)
            return "Connecting to " + connecting.name + "...";
        if (root.connectedNet) {
            const signal = Math.round(root.connectedNet.signalStrength * 100);
            return "Connected to " + root.connectedNet.name + " · " + signal + "%";
        }
        if (root.wifi.connected)
            return "Connected";
        return root.wiredConnected ? "Disconnected · Ethernet connected" : "Disconnected";
    }
    readonly property string headerGlyph: root.wifiConnected ? "\u{f0928}" : root.wifiReady ? "\uf1eb" : "\u{f092e}"
    readonly property color headerColor: root.wifiConnected ? Theme.good : root.wifiReady ? Theme.highlight : Theme.bad

    readonly property string emptyGlyph: {
        if (!root.wifi || !Networking.wifiHardwareEnabled || !Networking.wifiEnabled)
            return "\u{f092e}";
        return "\uf1eb";
    }
    readonly property string emptyTitle: {
        if (!root.wifi)
            return "No Wi-Fi adapter";
        if (!Networking.wifiHardwareEnabled)
            return "Wi-Fi is blocked";
        if (!Networking.wifiEnabled)
            return "Wi-Fi is off";
        return root.wifi.scannerEnabled ? "Scanning for networks..." : "No networks found";
    }
    readonly property string emptySubtitle: {
        if (!root.wifi)
            return "No wireless device was found on this machine.";
        if (!Networking.wifiHardwareEnabled)
            return "Enable wireless with the hardware switch or rfkill.";
        if (!Networking.wifiEnabled)
            return "Turn it on to view nearby networks.";
        return root.wifi.scannerEnabled
            ? "Nearby networks will appear here."
            : "Press Scan to search again.";
    }
    readonly property bool emptyScanning: root.wifiReady && root.wifi !== null
        && root.wifi.scannerEnabled && root.networks.length === 0

    anchors {
        top: true
        right: true
    }
    margins {
        top: 44
        right: 8
    }
    implicitWidth: 400
    implicitHeight: layout.implicitHeight + 32
    color: "transparent"
    visible: root.opened
    exclusiveZone: -1
    focusable: true

    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    function updatePosition() {
        const win = root.owner ? root.owner.QsWindow.window : null;
        if (!win)
            return;
        if (win.screen)
            root.screen = win.screen;
        const pillRight = Math.round(root.owner.mapToItem(null, root.owner.width - root.owner.rightMargin, 0).x);
        root.margins.right = Math.max(8, Math.round(win.width - pillRight)) | 0;
    }

    function securityLabel(security): string {
        switch (security) {
        case WifiSecurityType.Wpa3SuiteB192:
        case WifiSecurityType.Sae:
            return "WPA3";
        case WifiSecurityType.Wpa2Eap:
            return "WPA2 Enterprise";
        case WifiSecurityType.Wpa2Psk:
            return "WPA2";
        case WifiSecurityType.WpaEap:
            return "WPA Enterprise";
        case WifiSecurityType.WpaPsk:
            return "WPA";
        case WifiSecurityType.StaticWep:
        case WifiSecurityType.DynamicWep:
        case WifiSecurityType.Leap:
            return "Legacy";
        case WifiSecurityType.Owe:
            return "Enhanced Open";
        case WifiSecurityType.Open:
            return "Open";
        default:
            return "Secured";
        }
    }

    function isOpenNetwork(security): bool {
        return security === WifiSecurityType.Open || security === WifiSecurityType.Owe;
    }

    function isPskNetwork(security): bool {
        return security === WifiSecurityType.WpaPsk
            || security === WifiSecurityType.Wpa2Psk
            || security === WifiSecurityType.Sae;
    }

    function isValidPsk(psk): bool {
        if (psk.length >= 8 && psk.length <= 63)
            return true;
        return /^[0-9a-fA-F]{64}$/.test(psk);
    }

    function isBusy(net): bool {
        return net.stateChanging || net.state === ConnectionState.Connecting
            || net.state === ConnectionState.Disconnecting;
    }

    function networkSubtitle(net): string {
        if (net.state === ConnectionState.Connecting
            || (net.stateChanging && !net.connected && net.state !== ConnectionState.Disconnecting))
            return "Connecting...";
        if (net.state === ConnectionState.Disconnecting || (net.stateChanging && net.connected))
            return "Disconnecting...";
        if (net.connected)
            return "Connected · " + root.securityLabel(net.security);
        if (net.known)
            return "Saved · " + root.securityLabel(net.security);
        if (root.isOpenNetwork(net.security))
            return "Open network";
        return "Secured · " + root.securityLabel(net.security);
    }

    function failureText(net, reason): string {
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            return "A password is required to connect to " + net.name + ".";
        case ConnectionFailReason.WifiClientDisconnected:
            return "Connection to " + net.name + " was interrupted.";
        case ConnectionFailReason.WifiClientFailed:
            return "Could not connect to " + net.name + ".";
        case ConnectionFailReason.WifiAuthTimeout:
            return "Authentication with " + net.name + " timed out.";
        case ConnectionFailReason.WifiNetworkLost:
            return net.name + " is no longer in range.";
        default:
            return "Could not connect to " + net.name + ".";
        }
    }

    function setNotice(text, kind) {
        root.noticeText = text;
        root.noticeKind = kind || "error";
        if (text !== "")
            noticeTimer.restart();
        else
            noticeTimer.stop();
    }

    function clearNotice() {
        root.noticeText = "";
        noticeTimer.stop();
    }

    function startScan() {
        if (!root.wifi || !Networking.wifiEnabled)
            return;
        if (!root.wifi.scannerEnabled) {
            root.wifi.scannerEnabled = true;
            root.startedScan = true;
        }
    }

    function rescan() {
        if (!root.wifi || !Networking.wifiEnabled)
            return;
        root.startedScan = true;
        if (!root.wifi.scannerEnabled)
            root.wifi.scannerEnabled = true;
    }

    function stopScan() {
        if (root.startedScan && root.wifi && root.wifi.scannerEnabled)
            root.wifi.scannerEnabled = false;
        root.startedScan = false;
    }

    function openPasswordPrompt(net, error) {
        root.forgetNetwork = null;
        root.promptError = error || "";
        root.showPassword = false;
        passwordInput.text = "";
        root.promptNetwork = net;
        root.clearNotice();
        Qt.callLater(() => {
            if (root.promptNetwork)
                passwordInput.forceActiveFocus();
        });
    }

    function cancelPrompt() {
        if (root.promptNetwork === null)
            return;
        root.promptNetwork = null;
        root.promptError = "";
        root.pendingPskSsid = "";
        root.showPassword = false;
        passwordInput.text = "";
        if (root.opened) {
            Qt.callLater(() => {
                if (root.opened)
                    contentRoot.forceActiveFocus();
            });
        }
    }

    function submitPassword() {
        const net = root.promptNetwork;
        if (!net)
            return;
        const psk = passwordInput.text;
        if (!root.isValidPsk(psk)) {
            root.promptError = psk.length < 8
                ? "Password must be at least 8 characters."
                : "Use 63 characters or fewer, or a 64-character hex key.";
            return;
        }
        passwordInput.text = "";
        root.promptNetwork = null;
        root.promptError = "";
        root.showPassword = false;
        root.pendingPskSsid = net.name;
        net.connectWithPsk(psk);
        if (root.opened) {
            Qt.callLater(() => {
                if (root.opened)
                    contentRoot.forceActiveFocus();
            });
        }
    }

    function connectNetwork(net) {
        if (!net || !root.wifiReady || root.isBusy(net) || net.connected)
            return;
        root.clearNotice();
        if (net.known) {
            root.pendingPskSsid = "";
            net.connect();
            return;
        }
        if (root.isPskNetwork(net.security)) {
            root.openPasswordPrompt(net, "");
            return;
        }
        if (root.isOpenNetwork(net.security)) {
            root.pendingPskSsid = "";
            net.connect();
            return;
        }
        root.setNotice("This network needs configuration in NetworkManager before it can connect from here.", "warn");
    }

    function askForget(net) {
        if (!net || net.connected || root.isBusy(net))
            return;
        root.promptNetwork = null;
        root.promptError = "";
        passwordInput.text = "";
        root.forgetNetwork = net;
    }

    function cancelForget() {
        if (root.forgetNetwork === null)
            return;
        root.forgetNetwork = null;
        if (root.opened) {
            Qt.callLater(() => {
                if (root.opened)
                    contentRoot.forceActiveFocus();
            });
        }
    }

    function confirmForget() {
        const net = root.forgetNetwork;
        root.forgetNetwork = null;
        if (net)
            net.forget();
        root.setNotice("Saved network removed.", "info");
        if (root.opened)
            Qt.callLater(() => {
                if (root.opened)
                    contentRoot.forceActiveFocus();
            });
    }

    function handleFailure(net, reason) {
        if (root.pendingPskSsid === net.name) {
            root.pendingPskSsid = "";
            if (root.opened && reason === ConnectionFailReason.NoSecrets) {
                root.openPasswordPrompt(net, "Incorrect password. Check it and try again.");
                return;
            }
            if (root.opened && reason === ConnectionFailReason.WifiAuthTimeout) {
                root.openPasswordPrompt(net, "Authentication timed out. Check the password and try again.");
                return;
            }
        }
        if (!root.opened)
            return;
        if (reason === ConnectionFailReason.NoSecrets && root.isPskNetwork(net.security)) {
            root.openPasswordPrompt(net, "");
            return;
        }
        root.setNotice(root.failureText(net, reason),
            reason === ConnectionFailReason.WifiNetworkLost ? "warn" : "error");
    }

    function handleOpened() {
        root.updatePosition();
        root.promptNetwork = null;
        root.promptError = "";
        root.forgetNetwork = null;
        root.pendingPskSsid = "";
        root.showPassword = false;
        passwordInput.text = "";
        root.clearNotice();
        if (root.wifi && Networking.wifiEnabled)
            root.startScan();
        Qt.callLater(() => {
            if (root.opened)
                contentRoot.forceActiveFocus();
        });
    }

    function handleClosed() {
        root.promptNetwork = null;
        root.promptError = "";
        root.forgetNetwork = null;
        root.pendingPskSsid = "";
        root.showPassword = false;
        passwordInput.text = "";
        root.clearNotice();
        root.stopScan();
    }

    onOpenedChanged: {
        if (root.opened)
            root.handleOpened();
        else
            root.handleClosed();
    }
    onWifiChanged: {
        if (!root.wifi) {
            root.cancelPrompt();
            root.cancelForget();
        } else if (root.opened && Networking.wifiEnabled) {
            root.startScan();
        }
    }

    Connections {
        target: root.owner ? root.owner.QsWindow.window : null
        function onWidthChanged() {
            if (root.opened)
                root.updatePosition();
        }
    }

    Connections {
        target: Networking
        function onWifiEnabledChanged() {
            if (Networking.wifiEnabled) {
                if (root.opened)
                    root.startScan();
            } else {
                root.cancelPrompt();
                root.cancelForget();
                root.clearNotice();
                root.startedScan = false;
            }
        }
    }

    HyprlandFocusGrab {
        windows: root.grabWindows
        active: root.opened
        onCleared: PanelState.dismiss("wifi", root.owner)
    }

    Instantiator {
        // Track raw networks so signal handlers survive list re-sorting.
        model: root.wifi ? root.wifi.networks.values : []
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectionFailed(reason) {
                root.handleFailure(modelData, reason);
            }
            function onConnectedChanged() {
                if (modelData.connected && root.pendingPskSsid === modelData.name)
                    root.pendingPskSsid = "";
            }
        }
    }

    Timer {
        id: noticeTimer
        interval: 5000
        repeat: false
        onTriggered: root.noticeText = ""
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.panelBgTop }
            GradientStop { position: 1.0; color: root.panelBgBottom }
        }
        border.width: 1
        border.color: root.panelBorder
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                if (root.promptNetwork !== null)
                    root.cancelPrompt();
                else if (root.forgetNetwork !== null)
                    root.cancelForget();
                else
                    PanelState.dismiss("wifi", root.owner);
            }
        }

        Column {
            id: layout
            x: 16
            y: 16
            width: root.implicitWidth - 32
            spacing: 12

            // Header
            Row {
                width: parent.width
                spacing: 11

                Rectangle {
                    width: 38
                    height: 38
                    radius: 11
                    color: root.wifiReady ? Qt.rgba(0.2, 0.8, 1, 0.12) : Qt.rgba(1, 1, 1, 0.05)
                    border.width: 1
                    border.color: root.wifiReady ? Qt.rgba(0.2, 0.8, 1, 0.3) : Qt.rgba(1, 1, 1, 0.1)

                    Text {
                        anchors.centerIn: parent
                        text: root.headerGlyph
                        color: root.headerColor
                        font.family: Theme.fontFamily
                        font.pixelSize: 17
                    }
                }

                Column {
                    width: parent.width - 38 - 11 - 40 - 11
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "Wi-Fi"
                        color: Theme.white
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Text {
                        width: parent.width
                        text: root.headerSubtitle
                        elide: Text.ElideRight
                        color: root.wifiConnected ? Theme.good
                            : root.wifiReady ? root.textMuted : Theme.bad
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                ToggleSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Networking.wifiEnabled
                    enabled: root.wifi !== null && Networking.wifiHardwareEnabled
                    onToggled: value => Networking.wifiEnabled = value
                }
            }

            // Optional wired connection summary
            Rectangle {
                visible: root.viewingList && root.wiredConnected
                width: parent.width
                height: 32
                radius: 9
                color: Qt.rgba(0.26, 1, 0.62, 0.06)
                border.width: 1
                border.color: Qt.rgba(0.26, 1, 0.62, 0.22)

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u{f0201}"
                        color: Theme.good
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 24
                        text: "Ethernet connected" + (root.wired ? " · " + root.wired.name : "")
                        elide: Text.ElideRight
                        color: Qt.rgba(0.8, 0.84, 0.96, 0.72)
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }
            }

            // Error / warning notice
            Rectangle {
                visible: root.viewingList && root.noticeText !== ""
                width: parent.width
                height: noticeContent.implicitHeight + 14
                radius: 9
                color: root.noticeKind === "error"
                    ? Qt.rgba(0.9, 0.32, 0.29, 0.12)
                    : root.noticeKind === "warn"
                        ? Qt.rgba(0.94, 0.63, 0.25, 0.12)
                        : Qt.rgba(0.2, 0.8, 1, 0.09)
                border.width: 1
                border.color: root.noticeKind === "error"
                    ? Qt.rgba(0.9, 0.32, 0.29, 0.42)
                    : root.noticeKind === "warn"
                        ? Qt.rgba(0.94, 0.63, 0.25, 0.42)
                        : Qt.rgba(0.2, 0.8, 1, 0.3)

                Row {
                    id: noticeContent
                    x: 10
                    y: 7
                    width: parent.width - 20
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.noticeKind === "info" ? "\uf05a" : "\uf071"
                        color: root.noticeKind === "error" ? "#ff9a94"
                            : root.noticeKind === "warn" ? Theme.warn : Theme.highlight
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        width: parent.width - 22
                        text: root.noticeText
                        color: root.noticeKind === "error" ? "#ffc4bf"
                            : root.noticeKind === "warn" ? "#ffd9a8" : Qt.rgba(0.86, 0.95, 1, 0.82)
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Section header with scan control
            Item {
                visible: root.viewingList && root.wifiReady
                width: parent.width
                height: 26

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "NETWORKS"
                    color: root.textDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.4
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Spinner {
                        anchors.verticalCenter: parent.verticalCenter
                        running: root.wifi !== null && root.wifi.scannerEnabled
                        visible: running
                        size: 11
                        color: Theme.highlight
                    }

                    PanelButton {
                        small: true
                        glyph: "\uf021"
                        text: root.wifi !== null && root.wifi.scannerEnabled ? "Scanning" : "Scan"
                        enabled: root.wifi !== null && root.wifiReady && !root.wifi.scannerEnabled
                        onClicked: root.rescan()
                    }
                }
            }

            // Network list
            Item {
                visible: root.showList
                width: parent.width
                height: networkList.height

                ListView {
                    id: networkList
                    width: parent.width - 6
                    // Rows are fixed 56px with 6px spacing; cap at 356px.
                    height: Math.min(Math.max(0, root.networks.length * 62 - 6), 356)
                    spacing: 6
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.networks

                    delegate: Rectangle {
                        id: netRow
                        required property var modelData
                        readonly property var net: modelData
                        readonly property bool connected: net.connected
                        readonly property bool busy: root.isBusy(net)
                        readonly property bool hovered: rowMouse.containsMouse

                        width: networkList.width
                        height: 56
                        radius: 10
                        color: connected ? Qt.rgba(0.26, 1, 0.62, 0.065)
                            : hovered ? root.rowHover : root.rowBg
                        border.width: 1
                        border.color: connected ? Qt.rgba(0.26, 1, 0.62, 0.26)
                            : hovered ? Qt.rgba(0.2, 0.8, 1, 0.3) : Qt.rgba(1, 1, 1, 0.06)
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on border.color { ColorAnimation { duration: 110 } }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: netRow.connected || netRow.busy
                                ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: root.connectNetwork(netRow.net)
                        }

                        SignalBars {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            strength: netRow.net.signalStrength
                            activeColor: netRow.connected ? Theme.good : Theme.highlight
                        }

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 43
                            anchors.right: actions.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                width: parent.width
                                text: netRow.net.name
                                elide: Text.ElideRight
                                color: netRow.connected ? Theme.white : Qt.rgba(0.92, 0.95, 1, 0.9)
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.bold: netRow.connected
                            }

                            Text {
                                width: parent.width
                                text: root.networkSubtitle(netRow.net)
                                elide: Text.ElideRight
                                color: netRow.connected ? Qt.rgba(0.26, 1, 0.62, 0.88)
                                    : netRow.busy ? Theme.warn : root.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }

                        Row {
                            id: actions
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Spinner {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: netRow.busy
                                running: visible
                                size: 12
                                color: Theme.warn
                            }

                            PanelButton {
                                small: true
                                visible: netRow.connected && !netRow.busy
                                text: "Disconnect"
                                onClicked: netRow.net.disconnect()
                            }

                            PanelButton {
                                small: true
                                visible: netRow.net.known && !netRow.connected && !netRow.busy
                                text: "Forget"
                                danger: true
                                onClicked: root.askForget(netRow.net)
                            }
                        }
                    }
                }

                Rectangle {
                    visible: networkList.contentHeight > networkList.height + 1
                    x: parent.width - 3
                    y: networkList.visibleArea.yPosition * networkList.height
                    width: 3
                    height: Math.max(20, networkList.visibleArea.heightRatio * networkList.height)
                    radius: 1.5
                    color: Qt.rgba(1, 1, 1, 0.2)
                }
            }

            // Empty / disabled state
            Column {
                visible: root.showEmpty
                width: parent.width
                topPadding: 12
                bottomPadding: 8
                spacing: 8

                Spinner {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.emptyScanning
                    running: visible
                    size: 22
                    color: Theme.highlight
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !root.emptyScanning
                    text: root.emptyGlyph
                    color: root.wifiReady ? root.textMuted : Theme.bad
                    font.family: Theme.fontFamily
                    font.pixelSize: 26
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 24
                    horizontalAlignment: Text.AlignHCenter
                    text: root.emptyTitle
                    color: Theme.white
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                    wrapMode: Text.WordWrap
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 36
                    horizontalAlignment: Text.AlignHCenter
                    text: root.emptySubtitle
                    color: root.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }
            }

            // Password prompt
            Column {
                visible: root.promptNetwork !== null
                width: parent.width
                spacing: 10

                Rectangle {
                    width: 38
                    height: 38
                    radius: 11
                    color: Qt.rgba(0.2, 0.8, 1, 0.1)
                    border.width: 1
                    border.color: Qt.rgba(0.2, 0.8, 1, 0.26)

                    Text {
                        anchors.centerIn: parent
                        text: "\uf023"
                        color: Theme.highlight
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                    }
                }

                Text {
                    width: parent.width
                    text: "Connect to " + (root.promptNetwork ? root.promptNetwork.name : "")
                    elide: Text.ElideRight
                    color: Theme.white
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.bold: true
                }

                Text {
                    width: parent.width
                    text: "Enter the Wi-Fi password for this network."
                    color: root.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }

                Rectangle {
                    width: parent.width
                    height: 38
                    radius: 10
                    color: Qt.rgba(0, 0, 0, 0.28)
                    border.width: 1
                    border.color: passwordInput.activeFocus
                        ? Qt.rgba(0.2, 0.8, 1, 0.65)
                        : Qt.rgba(1, 1, 1, 0.12)
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    TextInput {
                        id: passwordInput
                        x: 12
                        y: 0
                        width: parent.width - 52
                        height: parent.height
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.white
                        selectionColor: Qt.rgba(0.2, 0.8, 1, 0.35)
                        selectedTextColor: Theme.white
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "\u2022"
                        clip: true
                        onAccepted: root.submitPassword()
                        onTextChanged: {
                            if (root.promptError !== "")
                                root.promptError = "";
                        }
                        Keys.onEscapePressed: event => {
                            event.accepted = true;
                            root.cancelPrompt();
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        radius: 8
                        color: revealMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: root.showPassword ? "\uf070" : "\uf06e"
                            color: root.showPassword ? Theme.highlight : root.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: revealMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.showPassword = !root.showPassword;
                                passwordInput.forceActiveFocus();
                            }
                        }
                    }
                }

                Text {
                    visible: root.promptError !== ""
                    width: parent.width
                    text: root.promptError
                    color: root.badText
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }

                Item {
                    width: parent.width
                    height: 32

                    Row {
                        anchors.right: parent.right
                        spacing: 8

                        PanelButton {
                            text: "Cancel"
                            onClicked: root.cancelPrompt()
                        }

                        PanelButton {
                            text: "Connect"
                            glyph: "\uf1eb"
                            primary: true
                            onClicked: root.submitPassword()
                        }
                    }
                }
            }

            // Forget confirmation
            Column {
                visible: root.forgetNetwork !== null
                width: parent.width
                spacing: 10

                Rectangle {
                    width: 38
                    height: 38
                    radius: 11
                    color: Qt.rgba(0.9, 0.32, 0.29, 0.12)
                    border.width: 1
                    border.color: Qt.rgba(0.9, 0.32, 0.29, 0.4)

                    Text {
                        anchors.centerIn: parent
                        text: "\uf1f8"
                        color: "#ff9a94"
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                }

                Text {
                    width: parent.width
                    text: "Forget " + (root.forgetNetwork ? root.forgetNetwork.name : "") + "?"
                    elide: Text.ElideRight
                    color: Theme.white
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.bold: true
                }

                Text {
                    width: parent.width
                    text: "The saved profile and password will be removed. You will need the password again next time."
                    color: root.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }

                Item {
                    width: parent.width
                    height: 32

                    Row {
                        anchors.right: parent.right
                        spacing: 8

                        PanelButton {
                            text: "Cancel"
                            onClicked: root.cancelForget()
                        }

                        PanelButton {
                            text: "Forget"
                            glyph: "\uf1f8"
                            danger: true
                            onClicked: root.confirmForget()
                        }
                    }
                }
            }
        }
    }
}
