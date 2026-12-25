pragma Singleton

import Quickshell
import QtQuick

// Tracks which popup panel is open and which BarItem instance owns it,
// so multiple monitors do not open duplicate panels.
Singleton {
    id: root

    property string open: ""
    property var owner: null

    function toggle(name, ownerItem) {
        if (open === name && owner === ownerItem) {
            reset();
        } else {
            open = name;
            owner = ownerItem;
        }
    }

    function isOpen(name, ownerItem): bool {
        return open === name && owner === ownerItem;
    }

    function dismiss(name, ownerItem) {
        if (open === name && owner === ownerItem)
            reset();
    }

    function reset() {
        open = "";
        owner = null;
    }
}
