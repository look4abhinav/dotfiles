import QtQuick

Column {
    id: root

    spacing: 12

    CardHeader {
        title: "Audio"
        subtitle: Audio.ready ? Audio.nodeName(Audio.sink) : "No output"
        figure: Audio.muted ? "Muted" : `${Audio.volume}%`
        figureColor: Audio.muted ? Theme.muted : Theme.text
        glyph: Audio.icon
        glyphColor: Audio.muted ? Theme.muted : Audio.tint
        ringProgress: Audio.muted ? 0 : Audio.volume / 100
        ringColor: Audio.tint
        markClickable: true
        onMarkClicked: Audio.toggleMute()
    }

    Column {
        width: parent.width
        spacing: 4

        CardLevel {
            glyph: Audio.icon
            name: "Volume"
            value: Audio.volume
            dimmed: Audio.muted
            available: Audio.ready
            accentColor: Audio.tint
            onMoved: v => Audio.setVolume(Math.round(v), false)
            onMarkClicked: Audio.toggleMute()
        }

        CardLevel {
            glyph: Audio.sourceIcon
            name: "Microphone"
            value: Audio.sourceVolume
            dimmed: Audio.sourceMuted
            available: Audio.sourceReady
            accentColor: Audio.sourceTint
            onMoved: v => Audio.setSourceVolume(Math.round(v))
            onMarkClicked: Audio.toggleSourceMute()
        }
    }

    Column {
        visible: Audio.streams.length > 0
        width: parent.width
        spacing: 4

        Text {
            text: "APPS"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLabel
            font.weight: Font.DemiBold
            color: Theme.muted
        }

        Repeater {
            model: Audio.streams

            CardLevel {
                required property var modelData
                glyph: "󰝚"
                name: Audio.streamName(modelData)
                value: modelData.audio ? Math.round(modelData.audio.volume * 100) : 0
                dimmed: modelData.audio ? modelData.audio.muted : false
                onMoved: v => Audio.setStreamVolume(modelData, Math.round(v))
                onMarkClicked: Audio.toggleStreamMute(modelData)
            }
        }
    }

    Column {
        visible: Audio.outputs.length > 0
        width: parent.width
        spacing: 4

        Text {
            text: "SPEAKERS"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLabel
            font.weight: Font.DemiBold
            color: Theme.muted
        }

        Repeater {
            model: Audio.outputs

            CardChoice {
                required property var modelData
                text: Audio.nodeName(modelData)
                chosen: Audio.sink === modelData
                onPicked: Audio.chooseOutput(modelData)
            }
        }
    }

    Column {
        visible: Audio.inputs.length > 0
        width: parent.width
        spacing: 4

        Text {
            text: "MICROPHONES"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLabel
            font.weight: Font.DemiBold
            color: Theme.muted
        }

        Repeater {
            model: Audio.inputs

            CardChoice {
                required property var modelData
                text: Audio.nodeName(modelData)
                chosen: Audio.source === modelData
                onPicked: Audio.chooseInput(modelData)
            }
        }
    }
}
