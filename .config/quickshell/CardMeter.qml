import QtQuick

Item {
    id: root

    property string name: ""
    property real fraction: 0
    property color tint: Theme.good
    property string note: ""

    width: parent ? parent.width : 0
    height: 22

    readonly property real clamped: Math.max(0, Math.min(1, root.fraction))

    Text {
        id: label
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 82
        text: root.name
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSmall
        color: Theme.muted
    }

    Rectangle {
        anchors.left: label.right
        anchors.right: val.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 6
        radius: 3
        color: Qt.rgba(1, 1, 1, 0.12)

        Rectangle {
            height: parent.height
            width: parent.width * root.clamped
            radius: 3
            color: root.tint
        }
    }

    Text {
        id: val
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.note !== "" ? `${Math.round(root.clamped * 100)}% ${root.note}` : `${Math.round(root.clamped * 100)}%`
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSmall
        color: Theme.text
    }
}
