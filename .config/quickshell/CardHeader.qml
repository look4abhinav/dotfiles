import QtQuick

Item {
    id: root

    property string title: ""
    property string subtitle: ""
    property string figure: ""
    property color figureColor: Theme.text
    property string glyph: ""
    property color glyphColor: Theme.indicator
    property real ringProgress: 0
    property color ringColor: Theme.indicator
    property bool markClickable: false

    default property alias trailing: trail.data
    signal markClicked()

    width: parent ? parent.width : 0
    height: Theme.cardMark

    RingIndicator {
        id: mark
        width: Theme.cardMark
        height: Theme.cardMark
        thickness: 3
        progress: root.ringProgress
        trackColor: Theme.indicatorDim
        fillColor: root.ringColor
        sweepDuration: 120

        Text {
            anchors.centerIn: parent
            width: 24
            height: 24
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.glyph
            font.family: Theme.fontMono
            font.pixelSize: 18
            color: root.glyphColor
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.markClickable
            cursorShape: root.markClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.markClicked()
        }
    }

    Column {
        anchors.left: mark.right
        anchors.leftMargin: 12
        anchors.right: rightBox.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMedium
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            width: parent.width
            visible: root.subtitle !== ""
            text: root.subtitle
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
            color: Theme.muted
        }
    }

    Row {
        id: rightBox
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Text {
            visible: root.figure !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.figure
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontFigure
            font.weight: Font.DemiBold
            color: root.figureColor
        }

        Row {
            id: trail
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
        }
    }
}
