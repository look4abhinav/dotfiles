import QtQuick

Item {
    id: root

    property string name: ""
    property string value: ""

    width: parent ? parent.width : 0
    height: 22

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.name
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSmall
        color: Theme.muted
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSmall
        color: Theme.text
    }
}
