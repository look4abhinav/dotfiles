import QtQuick
import Quickshell

// Small rotating glyph used for connecting, scanning and pairing states.
Item {
    id: root

    property color color: Theme.highlight
    property int size: 12
    property bool running: true

    implicitWidth: size + 2
    implicitHeight: size + 2

    Text {
        id: glyph
        anchors.centerIn: parent
        text: "\uf110"
        color: root.color
        font.family: Theme.fontFamily
        font.pixelSize: root.size
        opacity: root.running ? 1 : 0.35
        transformOrigin: Item.Center

        NumberAnimation on rotation {
            from: 0
            to: 360
            duration: 850
            loops: Animation.Infinite
            running: root.running && root.visible
        }
    }
}
