import QtQuick

Rectangle {
    id: root

    property string text: ""
    property bool chosen: false
    signal picked()

    width: parent ? parent.width : 0
    height: Theme.rowHeight
    radius: Theme.radiusSmall
    color: root.chosen
        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
        : (pick.containsMouse ? Theme.rowHover : Theme.rowFill)
    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    Text {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 42
        elide: Text.ElideRight
        text: root.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSmall
        font.weight: root.chosen ? Font.DemiBold : Font.Normal
        color: root.chosen ? Theme.text : Theme.muted
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: root.chosen
        text: "󰄬"
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontRegular
        color: Theme.accent
    }

    MouseArea {
        id: pick
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }
}
