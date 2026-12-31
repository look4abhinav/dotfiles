pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking

QtObject {
    id: root

    property bool wifiEnabled: true
    property bool scanning: false
    property string busySsid: ""
    property string error: ""
    property var networks: []

    readonly property var netDevices: Networking.devices.values
    readonly property NetworkDevice wifiDevice: root.netDevices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property NetworkDevice wiredDevice: root.netDevices.find(d => d.type === DeviceType.Ethernet) ?? null
    readonly property bool wired: root.wiredDevice !== null && root.wiredDevice.connected
    readonly property bool wifiConnected: root.wifiDevice !== null && root.wifiDevice.connected
    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full

    readonly property var activeNetwork: {
        if (!root.wifiConnected || !root.wifiDevice.networks)
            return null
        return root.wifiDevice.networks.values.find(n => n.connected) ?? null
    }

    readonly property string activeSsid: root.activeNetwork && root.activeNetwork.name ? root.activeNetwork.name : ""

    readonly property real wifiStrength: {
        if (!root.activeNetwork)
            return 0
        const raw = root.activeNetwork.signalStrength ?? 0
        return Math.max(0, Math.min(1, raw > 1 ? raw / 100 : raw))
    }

    readonly property real netRingProgress: {
        if (root.wired) return 1
        if (root.wifiConnected) return root.wifiStrength > 0 ? root.wifiStrength : 0.75
        return 0
    }

    readonly property color netRingColor: {
        if (root.wired) return Theme.good
        if (root.wifiConnected) return root.signalColor(Math.round(root.wifiStrength * 100))
        return Theme.indicatorDim
    }

    readonly property string linkLine: {
        const kind = root.wired ? "Wired" : (root.wifiConnected ? "Wireless" : "No link")
        return root.online ? `${kind} · internet reached` : kind
    }

    readonly property string netIcon: {
        if (root.wired) return "󰈀"
        if (root.wifiConnected) return root.signalIcon(Math.round(root.wifiStrength * 100))
        if (!root.wifiEnabled) return "󰤮"
        return "󰤯"
    }

    readonly property string netLabel: {
        if (root.wired) return "Wired"
        if (root.activeSsid !== "") return root.activeSsid
        return root.wifiEnabled ? "No Wi-Fi" : "Off"
    }

    readonly property BluetoothAdapter bt: Bluetooth.defaultAdapter
    readonly property bool btAvailable: root.bt !== null
    readonly property bool btEnabled: root.btAvailable && root.bt.enabled
    readonly property bool btDiscovering: root.btAvailable && root.bt.discovering

    readonly property var allBtDevices: (!root.btAvailable || !root.bt.devices) ? [] : root.bt.devices.values

    readonly property var namedBtDevices: {
        const list = root.allBtDevices.filter(d => (d.deviceName && d.deviceName !== "") || d.paired || d.connected || d.pairing)
        return list.slice().sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            if (a.paired !== b.paired) return a.paired ? -1 : 1
            return (a.name || "").localeCompare(b.name || "")
        })
    }

    readonly property var btConnectedDevices: root.namedBtDevices.filter(d => d.connected)
    readonly property int unnamedBtCount: root.allBtDevices.filter(d =>
        !((d.deviceName && d.deviceName !== "") || d.paired || d.connected || d.pairing)).length

    readonly property int btConnectedCount: root.btConnectedDevices.length

    readonly property var btBatteryDevice: {
        for (let i = 0; i < root.btConnectedDevices.length; i++) {
            const d = root.btConnectedDevices[i]
            if (d.batteryAvailable)
                return d
        }
        return null
    }

    readonly property bool btHasBattery: root.btBatteryDevice !== null
    readonly property real btBattery: root.btHasBattery ? Math.max(0, Math.min(1, root.btBatteryDevice.battery)) : 0

    readonly property real btRingProgress: {
        if (!root.btEnabled) return 0
        if (root.btHasBattery) return root.btBattery
        return root.btConnectedCount > 0 ? 1 : 0
    }

    readonly property color btRingColor: {
        if (!root.btEnabled) return Theme.indicatorDim
        if (root.btHasBattery) return root.batteryColor(root.btBattery)
        return root.btConnectedCount > 0 ? Theme.accent : Theme.indicatorDim
    }

    readonly property string btIcon: !root.btEnabled ? "󰂲" : (root.btConnectedCount > 0 ? "󰂱" : "󰂯")

    readonly property string btLabel: {
        if (!root.btEnabled) return "Off"
        if (root.btConnectedCount === 0) return "On"
        if (root.btConnectedCount === 1) return root.btConnectedDevices[0].name || "Connected"
        return `${root.btConnectedCount} devices`
    }

    function signalIcon(strength: int): string {
        if (strength >= 75) return "󰤨"
        if (strength >= 50) return "󰤥"
        if (strength >= 25) return "󰤢"
        return "󰤟"
    }

    function signalColor(strength: int): color {
        if (strength >= 65) return Theme.good
        if (strength >= 38) return Theme.warn
        return Theme.bad
    }

    function batteryColor(fraction: real): color {
        if (fraction <= 0.15) return Theme.bad
        if (fraction <= 0.35) return Theme.warn
        return Theme.good
    }

    function refreshRadio(): void { radioRead.running = true }

    function setWifi(on: bool): void {
        root.error = ""
        radioToggle.command = ["nmcli", "radio", "wifi", on ? "on" : "off"]
        radioToggle.running = true
    }

    function scan(rescan: bool): void {
        root.error = ""
        root.scanning = true
        wifiList.command = ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "dev", "wifi", "list", "--rescan", rescan ? "yes" : "no"]
        wifiList.running = true
    }

    function connectWifi(ssid: string, password: string): void {
        root.error = ""
        root.busySsid = ssid
        wifiAction.command = password !== ""
            ? ["nmcli", "dev", "wifi", "connect", ssid, "password", password]
            : ["nmcli", "dev", "wifi", "connect", ssid]
        wifiAction.running = true
    }

    function disconnectWifi(): void {
        if (!root.wifiDevice) return
        root.error = ""
        root.busySsid = root.activeSsid
        wifiAction.command = ["nmcli", "dev", "disconnect", root.wifiDevice.name]
        wifiAction.running = true
    }

    function toggleBluetooth(): void {
        if (root.btAvailable)
            root.bt.enabled = !root.bt.enabled
    }

    function connectBtDevice(device: var): void {
        if (!device) return
        if (device.connected)
            device.disconnect()
        else {
            if (!device.paired)
                device.pair()
            device.trusted = true
            device.connect()
        }
    }

    function forgetBtDevice(device: var): void {
        if (device && device.paired)
            device.forget()
    }

    function setBtDiscovering(on: bool): void {
        if (root.btAvailable && root.bt.enabled)
            root.bt.discovering = on
    }

    readonly property Process radioRead: Process {
        command: ["nmcli", "-t", "-f", "WIFI", "radio", "all"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.wifiEnabled = text.trim() === "enabled"
        }
    }

    readonly property Process radioToggle: Process {
        onExited: {
            root.refreshRadio()
            root.scan(false)
        }
    }

    readonly property Process wifiList: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}
                const rows = []
                const lines = text.split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (!line) continue
                    const parts = line.match(/^(\*?):(\d+):([^:]*):(.*)$/)
                    if (!parts) continue
                    const ssid = parts[4].replace(/\\:/g, ":").trim()
                    if (!ssid || seen[ssid]) continue
                    seen[ssid] = true
                    rows.push({
                        active: parts[1] === "*",
                        signal: parseInt(parts[2]) || 0,
                        secured: parts[3] !== "" && parts[3] !== "--",
                        ssid: ssid
                    })
                }
                rows.sort((a, b) => (a.active !== b.active) ? (a.active ? -1 : 1) : (b.signal - a.signal))
                root.networks = rows.slice(0, 12)
                root.scanning = false
            }
        }
        onExited: root.scanning = false
    }

    readonly property Process wifiAction: Process {
        stderr: StdioCollector {
            onStreamFinished: {
                const err = text.trim()
                if (err !== "")
                    root.error = err.split("\n")[0]
            }
        }
        onExited: {
            root.busySsid = ""
            root.refreshRadio()
            root.scan(false)
        }
    }
}
