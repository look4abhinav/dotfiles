import QtQuick

Item {
    id: root

    property string icon: ""
    property string label: ""
    property color tint: Theme.text
    property bool active: false
    property bool peekLabel: false
    property int maxLabelWidth: 132
    property bool showRing: false
    property real ringProgress: 0
    property color ringColor: Theme.indicator

    signal clicked(int button)
    signal wheel(int delta)

    readonly property bool showLabel: root.label !== "" && (!root.peekLabel || mouse.containsMouse || root.active)

    implicitWidth: row.implicitWidth + (root.showRing ? 10 : 12)
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.active
            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
            : (mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent")
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        RingIndicator {
            visible: root.showRing
            width: 22
            height: 22
            thickness: 2.3
            progress: root.ringProgress
            trackColor: Theme.indicatorDim
            fillColor: root.ringColor
            sweepDuration: 180
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                width: 14
                height: 14
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.icon
                font.family: Theme.fontMono
                font.pixelSize: 11
                color: root.active ? Theme.accent : root.tint
            }
        }

        Text {
            visible: !root.showRing
            width: 16
            height: 16
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            font.family: Theme.fontMono
            font.pixelSize: 12
            color: root.active ? Theme.accent : root.tint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.6)
        }

        Item {
            visible: root.label !== ""
            readonly property real targetW: Math.min(lbl.implicitWidth, root.maxLabelWidth)
            width: root.showLabel ? targetW : 0
            height: lbl.implicitHeight
            clip: true
            anchors.verticalCenter: parent.verticalCenter
            Behavior on width { NumberAnimation { duration: Theme.durationFast; easing.type: Easing.OutCubic } }

            Text {
                id: lbl
                width: Math.min(implicitWidth, root.maxLabelWidth)
                elide: Text.ElideRight
                text: root.label
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
                font.weight: Font.Medium
                color: Theme.text
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.6)
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => root.clicked(event.button)
        onWheel: event => root.wheel(event.angleDelta.y > 0 ? 5 : -5)
    }
}
