import QtQuick

Column {
    id: root

    spacing: 12

    CardHeader {
        title: "Brightness"
        subtitle: Brightness.device !== "" ? Brightness.device : "No backlight"
        figure: `${Brightness.percent}%`
        glyph: Brightness.icon
        glyphColor: Brightness.tint
        ringProgress: Brightness.percent / 100
        ringColor: Brightness.tint
    }

    CardLevel {
        glyph: Brightness.icon
        name: "Display"
        minimum: 5
        maximum: 100
        value: Brightness.percent
        available: Brightness.available
        accentColor: Brightness.tint
        onMoved: v => Brightness.setPercent(Math.round(v), false)
    }

    Item {
        visible: Brightness.sunsetAvailable
        width: parent.width
        height: 28

        Text {
            id: nlIcon
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: Brightness.nightLight ? "󰖔" : "󰖨"
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontMedium
            color: Brightness.nightLight ? Theme.accent : Theme.muted
        }

        Text {
            anchors.left: nlIcon.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: Brightness.nightLight ? `Night light · ${Brightness.nightTemp} K` : "Night light"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
            color: Theme.text
        }

        ToggleSwitch {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: Brightness.nightLight
            onToggled: Brightness.toggleNightLight()
        }
    }
}
