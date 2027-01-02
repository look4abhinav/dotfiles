import QtQuick

Item {
    id: root

    property string openPanel: ""
    property real anchorX: 0
    property real topY: Theme.barReserve + 8
    property real maxWidth: 1200

    signal requestClose()

    property string shownPanel: ""
    property real progress: 0

    readonly property bool active: root.shownPanel !== ""
    readonly property real cardWidth: {
        if (root.shownPanel === "session") return 396
        if (root.shownPanel === "network" || root.shownPanel === "bluetooth") return 364
        return 368
    }
    readonly property real cardHeight: (loader.item ? loader.item.implicitHeight : 80) + 34
    readonly property real targetX: Math.max(10, Math.min(root.maxWidth - root.cardWidth - 10, root.anchorX - root.cardWidth / 2))

    visible: root.active
    x: root.targetX
    y: root.topY - 10 * (1 - root.progress)
    width: root.cardWidth
    height: root.cardHeight

    Behavior on x {
        enabled: root.openPanel !== "" && root.progress > 0.2
        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
    }
    Behavior on width {
        enabled: root.openPanel !== "" && root.progress > 0.2
        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
    }
    Behavior on height {
        enabled: root.openPanel !== "" && root.progress > 0.2
        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
    }

    onOpenPanelChanged: {
        closeAnim.stop()
        if (root.openPanel !== "") {
            root.shownPanel = root.openPanel
            openAnim.restart()
        } else if (root.shownPanel !== "") {
            closeAnim.restart()
        }
    }

    NumberAnimation {
        id: openAnim
        target: root
        property: "progress"
        to: 1
        duration: 210
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: closeAnim
        NumberAnimation {
            target: root
            property: "progress"
            to: 0
            duration: 145
            easing.type: Easing.InCubic
        }
        ScriptAction {
            script: root.shownPanel = ""
        }
    }

    Item {
        anchors.fill: parent
        opacity: root.progress
        transformOrigin: Item.Top
        scale: 0.94 + 0.06 * root.progress

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 10
            anchors.leftMargin: -6
            anchors.rightMargin: -6
            anchors.bottomMargin: -14
            radius: Theme.islandRadius + 6
            color: Qt.rgba(0, 0, 0, 0.12)
        }

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 4
            anchors.leftMargin: -2
            anchors.rightMargin: -2
            anchors.bottomMargin: -6
            radius: Theme.islandRadius + 2
            color: Qt.rgba(0, 0, 0, 0.16)
        }

        Rectangle {
            id: card
            anchors.fill: parent
            radius: Theme.islandRadius
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.62)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.15)
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 44
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.09) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }

            Loader {
                id: loader
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 17
                sourceComponent: {
                    if (root.shownPanel === "network") return networkComp
                    if (root.shownPanel === "bluetooth") return bluetoothComp
                    if (root.shownPanel === "sound") return soundComp
                    if (root.shownPanel === "brightness") return brightnessComp
                    if (root.shownPanel === "power") return powerComp
                    if (root.shownPanel === "session") return sessionComp
                    return null
                }
            }
        }
    }

    Component { id: networkComp; NetworkPanel {} }
    Component { id: bluetoothComp; BluetoothPanel {} }
    Component { id: soundComp; SoundPanel {} }
    Component { id: brightnessComp; BrightnessPanel {} }
    Component { id: powerComp; PowerPanel {} }
    Component { id: sessionComp; SessionPanel { onClosed: root.requestClose() } }
}
