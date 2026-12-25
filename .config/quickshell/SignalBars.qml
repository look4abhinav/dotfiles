import QtQuick
import Quickshell

// Four-bar Wi-Fi signal indicator.
Item {
    id: root

    property real strength: 0
    property color activeColor: Theme.highlight

    readonly property int activeBars: strength <= 0 ? 0 : Math.max(1, Math.min(4, Math.ceil(strength * 4)))

    implicitWidth: 21
    implicitHeight: 15

    Row {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        spacing: 2

        Repeater {
            model: 4

            Rectangle {
                required property int index
                width: 3
                height: 4 + index * 3
                radius: 1
                color: index < root.activeBars ? root.activeColor : Qt.rgba(1, 1, 1, 0.16)
                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }
    }
}
