import QtQuick
import Quickshell

// Small pill toggle used in panel headers. The parent binds `checked`
// to the real backend state and applies changes in `onToggled`.
Item {
    id: root

    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 40
    implicitHeight: 22
    opacity: enabled ? 1 : 0.4

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked
            ? (mouse.containsMouse ? Theme.highlight : "#33ccff")
            : Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.15 : 0.09)
        border.width: 1
        border.color: root.checked ? Qt.rgba(0.66, 1, 1, 0.95) : Qt.rgba(1, 1, 1, 0.16)
        Behavior on color { ColorAnimation { duration: 140 } }

        Rectangle {
            width: 16
            height: 16
            radius: 8
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - 3 : 3
            color: root.checked ? "#061018" : Qt.rgba(1, 1, 1, 0.75)
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
