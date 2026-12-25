import Quickshell
import Quickshell.Bluetooth
import QtQuick

BarItem {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter ? adapter.enabled : false
    readonly property var connectedDevices: adapter
        ? adapter.devices.values.filter(d => d.connected)
        : []
    readonly property bool panelOpen: PanelState.isOpen("bluetooth", root)

    pillColor: root.panelOpen ? Qt.rgba(0.2, 0.8, 1, 0.14)
        : root.containsMouse ? Theme.pillHover : Theme.pillBg

    content: Text {
        text: !root.powered ? "\u{f00b2}"
            : root.connectedDevices.length > 0 ? "\u{f00af}"
            : "\u{f294}"
        color: root.powered ? Theme.good : Theme.bad
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
    }

    onClicked: PanelState.toggle("bluetooth", root)

    Tooltip {
        target: root.hoverItem
        suppressed: root.panelOpen
        html: {
            if (!root.adapter)
                return `Bluetooth: <span style="color:${Theme.bad}">No Controller</span>`;
            if (root.connectedDevices.length > 0) {
                let out = `Bluetooth: <span style="color:${Theme.good}">Connected</span>  ${Theme.escapeHtml(root.adapter.name)}`;
                const count = root.connectedDevices.length;
                out += `<br/><span style="color:${Theme.highlight}">${count} device${count > 1 ? "s" : ""}</span>`;
                for (const d of root.connectedDevices)
                    out += `<br/>${Theme.escapeHtml(d.name)}  ${d.address}`;
                return out;
            }
            if (root.powered) {
                let out = `Bluetooth: <span style="color:${Theme.warn}">On</span>`;
                if (root.adapter.discovering)
                    out += `  <span style="color:${Theme.highlight}">Scanning...</span>`;
                return out;
            }
            return `Bluetooth: <span style="color:${Theme.bad}">Off</span>`;
        }
    }

    BluetoothPanel {
        owner: root
    }
}
