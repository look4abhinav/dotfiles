import QtQuick
import Quickshell

// Compact action button shared by the Wi-Fi and Bluetooth panels.
Rectangle {
    id: root

    property string text: ""
    property string glyph: ""
    property bool primary: false
    property bool accent: false
    property bool danger: false
    property bool small: false
    signal clicked()

    implicitWidth: content.implicitWidth + (root.small ? 16 : 22)
    implicitHeight: root.small ? 24 : 32
    radius: root.small ? 7 : 9
    opacity: root.enabled ? 1 : 0.45

    color: root.primary
        ? (mouse.pressed ? "#1eb4e6" : mouse.containsMouse ? "#5fdaff" : "#33ccff")
        : root.danger
            ? (mouse.containsMouse ? Qt.rgba(0.9, 0.32, 0.29, 0.24) : Qt.rgba(0.9, 0.32, 0.29, 0.09))
            : root.accent
                ? (mouse.containsMouse ? Qt.rgba(0.2, 0.8, 1, 0.18) : Qt.rgba(0.2, 0.8, 1, 0.08))
                : (mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0.045))
    border.width: 1
    border.color: root.primary
        ? Qt.rgba(1, 1, 1, 0.22)
        : root.danger
            ? Qt.rgba(0.9, 0.32, 0.29, mouse.containsMouse ? 0.7 : 0.4)
            : root.accent
                ? Qt.rgba(0.2, 0.8, 1, mouse.containsMouse ? 0.55 : 0.28)
                : Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.22 : 0.11)
    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 100 } }

    readonly property color foreground: root.primary
        ? "#061018"
        : root.danger
            ? "#ffb3ad"
            : root.accent
                ? Theme.highlight
                : Qt.rgba(0.88, 0.92, 1, 0.82)

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        Text {
            visible: root.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            color: root.foreground
            font.family: Theme.fontFamily
            font.pixelSize: root.small ? 10 : 11
        }

        Text {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.foreground
            font.family: Theme.fontFamily
            font.pixelSize: root.small ? 10 : 11
            font.bold: root.primary
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
