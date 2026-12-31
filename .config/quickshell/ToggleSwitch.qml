import QtQuick

Rectangle {
    id: root

    property bool checked: false
    signal toggled()

    width: 38
    height: 22
    radius: 11
    color: root.checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.14)
    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    Rectangle {
        width: 16
        height: 16
        radius: 8
        y: 3
        x: root.checked ? parent.width - width - 3 : 3
        color: root.checked ? Theme.accentText : Theme.text
        Behavior on x { NumberAnimation { duration: Theme.durationFast; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
