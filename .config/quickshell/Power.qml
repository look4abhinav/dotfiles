pragma Singleton

import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower

QtObject {
    id: root

    property bool keepAwake: false

    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool hasBattery: root.battery !== null && root.battery.ready && root.battery.isLaptopBattery
    readonly property int percent: root.hasBattery ? Math.round(root.battery.percentage * 100) : 0
    readonly property bool charging: root.hasBattery && root.battery.state === UPowerDeviceState.Charging
    readonly property bool full: root.hasBattery && root.battery.state === UPowerDeviceState.FullyCharged
    readonly property real watts: root.hasBattery ? Math.abs(root.battery.changeRate ?? 0) : 0
    readonly property real energy: root.hasBattery ? (root.battery.energy ?? 0) : 0
    readonly property real energyCapacity: root.hasBattery ? (root.battery.energyCapacity ?? 0) : 0
    readonly property bool healthKnown: root.hasBattery && root.battery.healthSupported
    readonly property int health: root.healthKnown ? Math.round(root.battery.healthPercentage) : 0

    readonly property var glyphs: ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]

    readonly property string icon: {
        if (!root.hasBattery) return "󰚥"
        if (root.charging) return "󰂄"
        return root.glyphs[Math.max(0, Math.min(10, Math.round(root.percent / 10)))]
    }

    readonly property color tint: {
        if (!root.hasBattery) return Theme.muted
        if (root.charging || root.full) return Theme.good
        if (root.percent <= 15) return Theme.bad
        if (root.percent <= 35) return Theme.warn
        return Theme.good
    }

    readonly property string stateWord: {
        if (!root.hasBattery) return "Plugged in"
        if (root.full) return "Full"
        return root.charging ? "Charging" : "On battery"
    }

    readonly property string estimate: {
        if (!root.hasBattery || root.full) return ""
        const secs = root.charging ? root.battery.timeToFull : root.battery.timeToEmpty
        if (secs <= 0) return ""
        const h = Math.floor(secs / 3600)
        const m = Math.round((secs % 3600) / 60)
        const span = h > 0 ? `${h} h ${m} min` : `${m} min`
        return root.charging ? `${span} to full` : `${span} left`
    }

    readonly property var profiles: [
        { id: "power-saver", label: "Saver", icon: "󰌪" },
        { id: "balanced", label: "Balanced", icon: "󰾅" }
    ].concat(PowerProfiles.hasPerformanceProfile
        ? [{ id: "performance", label: "Perf", icon: "󰓅" }]
        : [])

    readonly property string profileId: {
        if (PowerProfiles.profile === PowerProfile.PowerSaver) return "power-saver"
        if (PowerProfiles.profile === PowerProfile.Performance) return "performance"
        return "balanced"
    }

    readonly property Process inhibitor: Process {
        command: ["systemd-inhibit", "--what=idle", "--who=quickshell", "--why=Stay awake enabled", "sleep", "infinity"]
        running: root.keepAwake
    }

    function setProfile(id: string): void {
        if (id === "power-saver") PowerProfiles.profile = PowerProfile.PowerSaver
        else if (id === "performance") PowerProfiles.profile = PowerProfile.Performance
        else PowerProfiles.profile = PowerProfile.Balanced
    }
}
