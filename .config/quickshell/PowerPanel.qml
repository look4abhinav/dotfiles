import QtQuick

Column {
    id: root

    spacing: 12

    CardHeader {
        title: "Battery"
        subtitle: Power.estimate !== "" ? `${Power.stateWord} · ${Power.estimate}` : Power.stateWord
        figure: Power.hasBattery ? `${Power.percent}%` : "AC"
        figureColor: Power.tint
        glyph: Power.icon
        glyphColor: Power.tint
        ringProgress: Power.hasBattery ? Power.percent / 100 : 1
        ringColor: Power.tint
    }

    Column {
        width: parent.width
        spacing: 6

        CardFact {
            visible: Power.hasBattery
            name: Power.charging ? "Going in" : "Coming out"
            value: Power.watts > 0 ? `${Power.watts.toFixed(1)} W` : "-"
        }

        CardFact {
            visible: Power.hasBattery
            name: "Energy"
            value: Power.energyCapacity > 0
                ? `${Power.energy.toFixed(1)} of ${Power.energyCapacity.toFixed(1)} Wh`
                : `${Power.energy.toFixed(1)} Wh`
        }

        CardMeter {
            visible: Power.healthKnown
            name: "Health"
            fraction: Power.health / 100
            tint: Power.health < 60 ? Theme.warn : Theme.good
            note: "of new"
        }

        Item {
            width: parent.width
            height: 28

            Text {
                id: awakeIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Power.keepAwake ? "󰅶" : "󰾪"
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontMedium
                color: Power.keepAwake ? Theme.accent : Theme.muted
            }

            Text {
                anchors.left: awakeIcon.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "Stay awake"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
                color: Theme.text
            }

            ToggleSwitch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Power.keepAwake
                onToggled: Power.keepAwake = !Power.keepAwake
            }
        }
    }

    SegmentedControl {
        width: parent.width
        options: Power.profiles
        current: Power.profileId
        onSelected: id => Power.setProfile(id)
    }
}
