import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

// Native Bluetooth popup anchored under the Bluetooth pill.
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

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool adapterReady: root.adapter !== null
    readonly property bool powered: root.adapter ? root.adapter.enabled : false
    readonly property bool adapterBusy: root.adapter
        ? (root.adapter.state === BluetoothAdapterState.Enabling
            || root.adapter.state === BluetoothAdapterState.Disabling)
        : false
    readonly property bool opened: PanelState.isOpen("bluetooth", root.owner)
    readonly property var connectedDevices: root.adapter
        ? root.adapter.devices.values.filter(d => d.connected)
        : []

    readonly property var devices: {
        const a = root.adapter;
        if (!a)
            return [];
        const list = a.devices.values.filter(d => {
            if (d.blocked)
                return false;
            if (d.connected || d.paired || d.bonded || d.pairing)
                return true;
            return root.displayName(d) !== d.address;
        });
        return list.slice().sort((x, y) => {
            if (x.connected !== y.connected)
                return x.connected ? -1 : 1;
            if (x.pairing !== y.pairing)
                return x.pairing ? -1 : 1;
            if (x.paired !== y.paired)
                return x.paired ? -1 : 1;
            return root.displayName(x).localeCompare(root.displayName(y));
        });
    }

    property var forgetDevice: null
    property string pairingAddress: ""
    property string connectingAddress: ""
    property string noticeText: ""
    property string noticeKind: "error"
    property bool startedDiscovery: false

    readonly property var grabWindows: {
        const windows = [root];
        const bar = root.owner ? root.owner.QsWindow.window : null;
        if (bar)
            windows.push(bar);
        return windows;
    }

    readonly property bool viewingList: root.forgetDevice === null
    readonly property bool showList: root.viewingList && root.adapterReady && root.powered
        && root.adapter !== null && root.adapter.state === BluetoothAdapterState.Enabled
        && root.devices.length > 0
    readonly property bool showEmpty: root.viewingList && !root.showList
    readonly property bool discovering: root.adapter !== null && root.adapter.discovering
    readonly property bool emptySpinner: root.emptyScanning || root.adapterBusy

    readonly property string headerGlyph: !root.powered ? "\u{f00b2}"
        : root.connectedDevices.length > 0 ? "\u{f00af}" : "\uf294"
    readonly property color headerColor: root.connectedDevices.length > 0 && root.powered
        ? Theme.good : root.powered ? Theme.highlight : Theme.bad
    readonly property string headerSubtitle: {
        const a = root.adapter;
        if (!a)
            return "No Bluetooth controller";
        switch (a.state) {
        case BluetoothAdapterState.Blocked:
            return "Blocked by rfkill";
        case BluetoothAdapterState.Enabling:
            return "Turning on...";
        case BluetoothAdapterState.Disabling:
            return "Turning off...";
        case BluetoothAdapterState.Disabled:
            return "Off";
        }
        const count = root.connectedDevices.length;
        const name = a.name && a.name.length > 0 ? a.name : "Ready";
        if (count > 0)
            return name + " · " + count + (count === 1 ? " device connected" : " devices connected");
        return name + " · On";
    }

    readonly property string emptyGlyph: {
        if (!root.adapter || root.adapter.state === BluetoothAdapterState.Blocked)
            return "\uf294";
        if (!root.powered)
            return "\u{f00b2}";
        return "\uf294";
    }
    readonly property string emptyTitle: {
        if (!root.adapter)
            return "No Bluetooth controller";
        switch (root.adapter.state) {
        case BluetoothAdapterState.Blocked:
            return "Bluetooth is blocked";
        case BluetoothAdapterState.Enabling:
            return "Turning on Bluetooth...";
        case BluetoothAdapterState.Disabling:
            return "Turning off Bluetooth...";
        case BluetoothAdapterState.Disabled:
            return "Bluetooth is off";
        }
        return root.discovering ? "Scanning for devices..." : "No devices found";
    }
    readonly property string emptySubtitle: {
        if (!root.adapter)
            return "Connect a Bluetooth adapter to manage devices.";
        switch (root.adapter.state) {
        case BluetoothAdapterState.Blocked:
            return "Unblock it with rfkill or the hardware switch.";
        case BluetoothAdapterState.Enabling:
        case BluetoothAdapterState.Disabling:
            return "This only takes a moment.";
        case BluetoothAdapterState.Disabled:
            return "Turn it on to pair and connect devices.";
        }
        return root.discovering
            ? "Nearby devices will appear here."
            : "Press Scan to search again.";
    }
    readonly property bool emptyScanning: root.adapterReady && root.adapter !== null
        && root.adapter.enabled && root.adapter.state === BluetoothAdapterState.Enabled
        && root.discovering && root.devices.length === 0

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

    function displayName(device): string {
        if (!device)
            return "";
        if (device.name && device.name.length > 0)
            return device.name;
        if (device.deviceName && device.deviceName.length > 0)
            return device.deviceName;
        return device.address;
    }

    function deviceGlyph(device): string {
        const icon = (device.icon || "").toLowerCase();
        const name = (root.displayName(device) || "").toLowerCase();
        if (icon.includes("headset") || icon.includes("headphone") || icon.includes("audio")
            || name.includes("headphone") || name.includes("airpods") || name.includes("soundbar"))
            return "\uf025";
        if (icon.includes("keyboard") || name.includes("keyboard") || name.includes("k380"))
            return "\uf11c";
        if (icon.includes("mouse"))
            return "\uf245";
        if (icon.includes("gaming") || icon.includes("joystick"))
            return "\uf11b";
        if (icon.includes("phone") || icon.includes("mobile"))
            return "\uf10b";
        if (icon.includes("printer"))
            return "\uf02f";
        if (icon.includes("camera"))
            return "\uf030";
        if (icon.includes("computer") || icon.includes("display"))
            return "\uf108";
        return "\uf294";
    }

    function deviceBusy(device): bool {
        return device.pairing
            || device.state === BluetoothDeviceState.Connecting
            || device.state === BluetoothDeviceState.Disconnecting;
    }

    function deviceStatus(device): string {
        if (device.pairing)
            return "Pairing...";
        if (device.state === BluetoothDeviceState.Connecting)
            return "Connecting...";
        if (device.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting...";
        if (device.connected) {
            return device.batteryAvailable
                ? "Connected · " + Math.round(device.battery * 100) + "%"
                : "Connected";
        }
        if (device.paired || device.bonded)
            return "Paired";
        return "Available";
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

    function startDiscovery() {
        if (!root.adapter || !root.adapter.enabled || root.adapter.state !== BluetoothAdapterState.Enabled)
            return;
        if (!root.adapter.discovering) {
            root.startedDiscovery = true;
            root.adapter.discovering = true;
        }
    }

    function rescan() {
        if (!root.adapter || !root.adapter.enabled || root.adapter.state !== BluetoothAdapterState.Enabled)
            return;
        root.startedDiscovery = true;
        if (!root.adapter.discovering)
            root.adapter.discovering = true;
    }

    function stopDiscovery() {
        if (root.startedDiscovery && root.adapter && root.adapter.discovering)
            root.adapter.discovering = false;
        root.startedDiscovery = false;
    }

    function pairDevice(device) {
        if (!device || !root.powered || device.pairing || device.connected)
            return;
        root.clearNotice();
        root.connectingAddress = "";
        root.pairingAddress = device.address;
        device.pair();
        pairCheckTimer.restart();
    }

    function completePairing(device) {
        if (root.pairingAddress !== device.address)
            return;
        root.pairingAddress = "";
        pairCheckTimer.stop();
        root.clearNotice();
        if (device.connected)
            return;
        root.connectingAddress = device.address;
        device.connect();
    }

    function checkPairingOutcome() {
        const address = root.pairingAddress;
        if (!address)
            return;
        const device = root.adapter
            ? root.adapter.devices.values.find(d => d.address === address)
            : null;
        if (!device) {
            root.pairingAddress = "";
            return;
        }
        if (device.paired || device.bonded) {
            root.completePairing(device);
            return;
        }
        if (device.pairing) {
            pairCheckTimer.restart();
            return;
        }
        root.pairingAddress = "";
        if (root.opened)
            root.setNotice("Pairing with " + root.displayName(device) + " did not complete.", "warn");
    }

    function cancelPairing(device) {
        if (!device)
            return;
        device.cancelPair();
        if (root.pairingAddress === device.address)
            root.pairingAddress = "";
        pairCheckTimer.stop();
    }

    function handlePairedChanged(device) {
        if (device.paired && root.pairingAddress === device.address)
            root.completePairing(device);
    }

    function handlePairingChanged(device) {
        if (!device.pairing && root.pairingAddress === device.address) {
            if (device.paired || device.bonded)
                root.completePairing(device);
            else
                pairCheckTimer.restart();
        }
    }

    function handleStateChanged(device) {
        if (device.state === BluetoothDeviceState.Connecting) {
            root.connectingAddress = device.address;
            return;
        }
        if (device.state === BluetoothDeviceState.Disconnected && root.connectingAddress === device.address) {
            root.connectingAddress = "";
            if (root.opened)
                root.setNotice("Could not connect to " + root.displayName(device) + ".", "error");
        }
    }

    function handleConnectedChanged(device) {
        if (device.connected) {
            if (root.connectingAddress === device.address)
                root.connectingAddress = "";
            root.clearNotice();
            return;
        }
        if (device.state === BluetoothDeviceState.Disconnected && root.connectingAddress === device.address) {
            root.connectingAddress = "";
            if (root.opened)
                root.setNotice("Could not connect to " + root.displayName(device) + ".", "error");
        }
    }

    function activateDevice(device) {
        if (!device || !root.powered || device.blocked || device.pairing || device.connected)
            return;
        if (device.state === BluetoothDeviceState.Connecting
            || device.state === BluetoothDeviceState.Disconnecting)
            return;
        root.clearNotice();
        if (device.paired || device.bonded) {
            root.connectingAddress = device.address;
            device.connect();
        } else {
            root.pairDevice(device);
        }
    }

    function askForget(device) {
        if (!device || device.connected || root.deviceBusy(device))
            return;
        root.forgetDevice = device;
    }

    function cancelForget() {
        if (root.forgetDevice === null)
            return;
        root.forgetDevice = null;
        if (root.opened) {
            Qt.callLater(() => {
                if (root.opened)
                    contentRoot.forceActiveFocus();
            });
        }
    }

    function confirmForget() {
        const device = root.forgetDevice;
        root.forgetDevice = null;
        if (device) {
            const name = root.displayName(device);
            device.forget();
            root.setNotice("Removed " + name + ".", "info");
        }
        if (root.opened) {
            Qt.callLater(() => {
                if (root.opened)
                    contentRoot.forceActiveFocus();
            });
        }
    }

    function handleOpened() {
        root.updatePosition();
        root.forgetDevice = null;
        root.clearNotice();
        root.pairingAddress = "";
        root.connectingAddress = "";
        pairCheckTimer.stop();
        if (root.adapter && root.adapter.enabled && root.adapter.state === BluetoothAdapterState.Enabled)
            root.startDiscovery();
        Qt.callLater(() => {
            if (root.opened)
                contentRoot.forceActiveFocus();
        });
    }

    function handleClosed() {
        root.forgetDevice = null;
        root.clearNotice();
        root.pairingAddress = "";
        root.connectingAddress = "";
        pairCheckTimer.stop();
        root.stopDiscovery();
    }

    onOpenedChanged: {
        if (root.opened)
            root.handleOpened();
        else
            root.handleClosed();
    }
    onAdapterChanged: {
        root.forgetDevice = null;
        root.pairingAddress = "";
        root.connectingAddress = "";
        pairCheckTimer.stop();
        root.clearNotice();
        if (root.opened && root.adapter && root.adapter.enabled
            && root.adapter.state === BluetoothAdapterState.Enabled)
            root.startDiscovery();
    }

    Connections {
        target: root.owner ? root.owner.QsWindow.window : null
        function onWidthChanged() {
            if (root.opened)
                root.updatePosition();
        }
    }

    Connections {
        target: root.adapter
        function onEnabledChanged() {
            if (!root.adapter)
                return;
            if (!root.adapter.enabled) {
                root.stopDiscovery();
                root.forgetDevice = null;
                root.pairingAddress = "";
                root.connectingAddress = "";
                pairCheckTimer.stop();
                root.clearNotice();
            } else if (root.opened && root.adapter.state === BluetoothAdapterState.Enabled) {
                root.startDiscovery();
            }
        }
        function onStateChanged() {
            if (!root.adapter)
                return;
            if (root.adapter.state === BluetoothAdapterState.Enabled) {
                if (root.opened && root.adapter.enabled)
                    root.startDiscovery();
            } else if (root.adapter.state === BluetoothAdapterState.Disabling
                || root.adapter.state === BluetoothAdapterState.Disabled) {
                root.stopDiscovery();
                root.forgetDevice = null;
                root.pairingAddress = "";
                root.connectingAddress = "";
                pairCheckTimer.stop();
                root.clearNotice();
            }
        }
        function onDiscoveringChanged() {
            if (!root.adapter || root.adapter.discovering)
                return;
            if (root.startedDiscovery)
                root.startedDiscovery = false;
        }
    }

    HyprlandFocusGrab {
        windows: root.grabWindows
        active: root.opened
        onCleared: PanelState.dismiss("bluetooth", root.owner)
    }

    Instantiator {
        // Track raw adapter devices so signal handlers survive list re-sorting.
        model: root.adapter ? root.adapter.devices.values : []
        delegate: Connections {
            required property var modelData
            target: modelData
            function onPairedChanged() {
                root.handlePairedChanged(modelData);
            }
            function onPairingChanged() {
                root.handlePairingChanged(modelData);
            }
            function onStateChanged() {
                root.handleStateChanged(modelData);
            }
            function onConnectedChanged() {
                root.handleConnectedChanged(modelData);
            }
        }
    }

    Timer {
        id: noticeTimer
        interval: 5000
        repeat: false
        onTriggered: root.noticeText = ""
    }

    Timer {
        id: pairCheckTimer
        interval: 800
        repeat: false
        onTriggered: root.checkPairingOutcome()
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
                if (root.forgetDevice !== null)
                    root.cancelForget();
                else
                    PanelState.dismiss("bluetooth", root.owner);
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
                    color: root.powered
                        ? (root.connectedDevices.length > 0
                            ? Qt.rgba(0.26, 1, 0.62, 0.1)
                            : Qt.rgba(0.2, 0.8, 1, 0.12))
                        : Qt.rgba(1, 1, 1, 0.05)
                    border.width: 1
                    border.color: root.powered
                        ? (root.connectedDevices.length > 0
                            ? Qt.rgba(0.26, 1, 0.62, 0.35)
                            : Qt.rgba(0.2, 0.8, 1, 0.3))
                        : Qt.rgba(1, 1, 1, 0.1)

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
                        text: "Bluetooth"
                        color: Theme.white
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Text {
                        width: parent.width
                        text: root.headerSubtitle
                        elide: Text.ElideRight
                        color: root.connectedDevices.length > 0 && root.powered
                            ? Theme.good : root.powered ? root.textMuted : Theme.bad
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                ToggleSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.adapter !== null && root.adapter.enabled
                    enabled: root.adapterReady && !root.adapterBusy
                    onToggled: value => {
                        if (root.adapter)
                            root.adapter.enabled = value;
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
                visible: root.showList
                width: parent.width
                height: 26

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "DEVICES"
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
                        running: root.discovering
                        visible: running
                        size: 11
                        color: Theme.highlight
                    }

                    PanelButton {
                        small: true
                        glyph: "\uf021"
                        text: root.discovering ? "Scanning" : "Scan"
                        enabled: root.adapterReady && root.powered && !root.adapterBusy && !root.discovering
                        onClicked: root.rescan()
                    }
                }
            }

            // Device list
            Item {
                visible: root.showList
                width: parent.width
                height: deviceList.height

                ListView {
                    id: deviceList
                    width: parent.width - 6
                    // Rows are fixed 58px with 6px spacing; cap at 356px.
                    height: Math.min(Math.max(0, root.devices.length * 64 - 6), 356)
                    spacing: 6
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.devices

                    delegate: Rectangle {
                        id: deviceRow
                        required property var modelData
                        readonly property var device: modelData
                        readonly property bool connected: device.connected
                        readonly property bool busy: root.deviceBusy(device)
                        readonly property bool hovered: rowMouse.containsMouse

                        width: deviceList.width
                        height: 58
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
                            cursorShape: deviceRow.connected || deviceRow.busy
                                ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: root.activateDevice(deviceRow.device)
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 34
                            height: 34
                            radius: 10
                            color: deviceRow.connected
                                ? Qt.rgba(0.26, 1, 0.62, 0.1)
                                : Qt.rgba(1, 1, 1, 0.045)
                            border.width: 1
                            border.color: deviceRow.connected
                                ? Qt.rgba(0.26, 1, 0.62, 0.3)
                                : Qt.rgba(1, 1, 1, 0.08)

                            Text {
                                anchors.centerIn: parent
                                visible: !deviceRow.device.pairing
                                text: root.deviceGlyph(deviceRow.device)
                                color: deviceRow.connected ? Theme.good
                                    : deviceRow.hovered ? Theme.highlight : root.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                            }

                            Spinner {
                                anchors.centerIn: parent
                                visible: deviceRow.device.pairing
                                running: visible
                                size: 13
                                color: Theme.warn
                            }
                        }

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 56
                            anchors.right: actions.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                width: parent.width
                                text: root.displayName(deviceRow.device)
                                elide: Text.ElideRight
                                color: deviceRow.connected ? Theme.white
                                    : deviceRow.device.paired || deviceRow.device.bonded
                                        ? Qt.rgba(0.92, 0.95, 1, 0.9)
                                        : Qt.rgba(0.86, 0.9, 1, 0.72)
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.bold: deviceRow.connected
                            }

                            Text {
                                width: parent.width
                                text: root.deviceStatus(deviceRow.device)
                                elide: Text.ElideRight
                                color: deviceRow.connected ? Qt.rgba(0.26, 1, 0.62, 0.88)
                                    : deviceRow.busy ? Theme.warn : root.textMuted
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

                            PanelButton {
                                small: true
                                visible: deviceRow.device.pairing
                                text: "Cancel"
                                danger: true
                                onClicked: root.cancelPairing(deviceRow.device)
                            }

                            Spinner {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !deviceRow.device.pairing
                                    && (deviceRow.device.state === BluetoothDeviceState.Connecting
                                        || deviceRow.device.state === BluetoothDeviceState.Disconnecting)
                                running: visible
                                size: 12
                                color: Theme.warn
                            }

                            PanelButton {
                                small: true
                                visible: deviceRow.connected && !deviceRow.busy
                                text: "Disconnect"
                                onClicked: deviceRow.device.disconnect()
                            }

                            PanelButton {
                                small: true
                                accent: true
                                visible: !deviceRow.connected && !deviceRow.busy
                                    && (deviceRow.device.paired || deviceRow.device.bonded)
                                text: "Connect"
                                onClicked: root.activateDevice(deviceRow.device)
                            }

                            PanelButton {
                                small: true
                                danger: true
                                visible: !deviceRow.connected && !deviceRow.busy
                                    && (deviceRow.device.paired || deviceRow.device.bonded)
                                glyph: "\uf1f8"
                                onClicked: root.askForget(deviceRow.device)
                            }

                            PanelButton {
                                small: true
                                accent: true
                                visible: !deviceRow.connected && !deviceRow.busy
                                    && !deviceRow.device.paired && !deviceRow.device.bonded
                                text: "Pair"
                                onClicked: root.activateDevice(deviceRow.device)
                            }
                        }
                    }
                }

                Rectangle {
                    visible: deviceList.contentHeight > deviceList.height + 1
                    x: parent.width - 3
                    y: deviceList.visibleArea.yPosition * deviceList.height
                    width: 3
                    height: Math.max(20, deviceList.visibleArea.heightRatio * deviceList.height)
                    radius: 1.5
                    color: Qt.rgba(1, 1, 1, 0.2)
                }
            }

            // Empty / disabled / scanning state
            Column {
                visible: root.showEmpty
                width: parent.width
                topPadding: 12
                bottomPadding: 8
                spacing: 8

                Spinner {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.emptySpinner
                    running: visible
                    size: 22
                    color: Theme.highlight
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !root.emptySpinner
                    text: root.emptyGlyph
                    color: root.powered ? root.textMuted : Theme.bad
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

            // Forget confirmation
            Column {
                visible: root.forgetDevice !== null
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
                    text: "Forget " + (root.forgetDevice ? root.displayName(root.forgetDevice) : "") + "?"
                    elide: Text.ElideRight
                    color: Theme.white
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.bold: true
                }

                Text {
                    width: parent.width
                    text: "The pairing information will be removed. You will need to pair this device again to use it."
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
