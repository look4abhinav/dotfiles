import QtQuick

Item {
    id: root

    property string glyph: ""
    property string name: ""
    property real value: 0
    property real minimum: 0
    property real maximum: 100
    property bool dimmed: false
    property bool available: true
    property color accentColor: Theme.accent

    signal moved(real newValue)
    signal markClicked()

    width: parent ? parent.width : 0
    height: Theme.rowHeight
    readonly property real fraction: Math.max(0, Math.min(1, (root.value - root.minimum) / Math.max(1, root.maximum - root.minimum)))

    Text {
        id: mark
        width: 20
        height: 20
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.glyph
        font.family: Theme.fontMono
        font.pixelSize: 14
        color: root.dimmed ? Theme.muted : Theme.text
        opacity: root.dimmed ? 0.5 : 1

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: root.markClicked()
        }
    }

    Text {
        id: label
        anchors.left: mark.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 88
        elide: Text.ElideRight
        text: root.name
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSmall
        color: root.dimmed ? Theme.muted : Theme.text
    }

    Rectangle {
        id: track
        anchors.left: label.right
        anchors.leftMargin: 8
        anchors.right: pct.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 6
        radius: 3
        color: Qt.rgba(1, 1, 1, 0.12)

        Rectangle {
            height: parent.height
            width: parent.width * root.fraction
            radius: 3
            color: root.dimmed ? Theme.muted : root.accentColor
        }

        Rectangle {
            width: 13
            height: 13
            radius: 7
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * root.fraction - width / 2))
            color: root.dimmed ? Theme.muted : Theme.text
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            enabled: root.available
            cursorShape: Qt.PointingHandCursor
            function update(mouseX: real): void {
                const ratio = Math.max(0, Math.min(1, mouseX / track.width))
                root.moved(root.minimum + ratio * (root.maximum - root.minimum))
            }
            onPressed: mouse => update(mouse.x - 8)
            onPositionChanged: mouse => { if (pressed) update(mouse.x - 8) }
        }
    }

    Text {
        id: pct
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        horizontalAlignment: Text.AlignRight
        text: `${Math.round(root.value)}%`
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSmall
        color: root.dimmed ? Theme.muted : Theme.text
    }
}
