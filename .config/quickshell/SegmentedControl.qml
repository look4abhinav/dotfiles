import QtQuick

Rectangle {
    id: root

    property var options: []
    property string current: ""
    signal selected(string id)

    height: 34
    radius: 10
    color: Theme.rowFill
    border.width: 1
    border.color: Theme.rim

    readonly property int count: Math.max(1, root.options.length)
    readonly property int selectedIndex: {
        for (let i = 0; i < root.options.length; i++)
            if (root.options[i].id === root.current)
                return i
        return 0
    }
    readonly property real segWidth: (width - 6) / root.count

    Rectangle {
        y: 3
        x: 3 + root.selectedIndex * root.segWidth
        width: root.segWidth
        height: parent.height - 6
        radius: 7
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24)
        border.width: 1
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
        Behavior on x { NumberAnimation { duration: Theme.durationFast; easing.type: Easing.OutCubic } }
    }

    Row {
        anchors.fill: parent
        anchors.margins: 3

        Repeater {
            model: root.options

            Item {
                required property var modelData
                readonly property bool chosen: modelData.id === root.current
                width: root.segWidth
                height: parent.height

                Row {
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.icon || ""
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSmall
                        color: chosen ? Theme.accent : Theme.muted
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label || ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSmall
                        font.weight: chosen ? Font.DemiBold : Font.Normal
                        color: chosen ? Theme.text : Theme.muted
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(modelData.id)
                }
            }
        }
    }
}
