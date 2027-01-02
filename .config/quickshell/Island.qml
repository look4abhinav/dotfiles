import QtQuick
import Quickshell
import Quickshell.Widgets

Rectangle {
    id: root

    property string osdIcon: ""
    property string osdLabel: ""
    property real osdFraction: 0
    property color osdTint: Theme.accent
    property bool osdActive: false

    readonly property bool showingNotif: Notifs.visible
    readonly property bool hoverExpanded: !root.showingNotif && !root.osdActive && hover.hovered
    readonly property bool expanded: root.showingNotif || root.hoverExpanded
    readonly property bool showMediaHover: root.hoverExpanded && Media.available
    readonly property var notif: Notifs.current
    readonly property var notifButtons: Notifs.buttonsOf(root.notif)
    readonly property var notifBadge: {
        const n = root.notif
        if (!n) return null
        if (Notifs.critical)
            return { glyph: "󰀦", color: Theme.bad, ring: true }
        if (n.appName === "HyperVoice") {
            const s = (n.summary || "").toLowerCase()
            if (s.startsWith("recording"))
                return { glyph: "󰍬", color: Theme.bad, ring: true }
            if (s.startsWith("transcrib"))
                return { glyph: "󱑽", color: Theme.accent, ring: true }
            if (s.startsWith("enhanc"))
                return { glyph: "󰙴", color: Theme.yellow, ring: true }
            if (s.startsWith("done"))
                return { glyph: "󰄬", color: Theme.good, ring: true }
            return { glyph: "󰍬", color: Theme.accent, ring: true }
        }
        return null
    }
    readonly property var locale: Qt.locale()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Timer {
        id: osdTimer
        interval: 1600
        onTriggered: root.osdActive = false
    }

    Timer {
        id: mediaTick
        interval: 1000
        repeat: true
        running: root.showMediaHover && Media.playing
        onTriggered: {
            if (Media.active)
                Media.active.positionChanged()
        }
    }

    function showOsd(icon: string, label: string, fraction: real, tint: color): void {
        if (root.showingNotif) return
        root.osdIcon = icon
        root.osdLabel = label
        root.osdFraction = Math.max(0, Math.min(1, fraction))
        root.osdTint = tint
        root.osdActive = true
        osdTimer.restart()
    }

    width: {
        if (root.showingNotif) return 420
        if (root.osdActive) return 236
        if (root.showMediaHover) return 398
        if (root.hoverExpanded) return 252
        return restRow.implicitWidth + 28
    }

    height: {
        if (root.showingNotif) return notifBox.implicitHeight + 24
        if (root.osdActive) return 32
        if (root.showMediaHover) return 112
        if (root.hoverExpanded) return 72
        return Theme.barHeight + 2
    }

    topLeftRadius: 0
    topRightRadius: 0
    bottomLeftRadius: Theme.islandRadius
    bottomRightRadius: Theme.islandRadius
    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.52)
    border.width: root.expanded || root.osdActive ? 1 : 0
    border.color: root.showingNotif && Notifs.critical ? Theme.bad : Qt.rgba(1, 1, 1, 0.16)
    clip: true

    Behavior on width { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.border.width
        anchors.topMargin: 0
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: Math.max(0, Theme.islandRadius - root.border.width)
        bottomRightRadius: Math.max(0, Theme.islandRadius - root.border.width)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.04) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.11) }
        }
    }

    HoverHandler { id: hover }

    Row {
        id: restRow
        anchors.centerIn: parent
        spacing: 8
        opacity: (!root.expanded && !root.osdActive) ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

        ClippingRectangle {
            visible: Media.available && Media.artUrl !== ""
            width: 15
            height: 15
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.hover

            Image {
                anchors.fill: parent
                source: Media.artUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 30
                sourceSize.height: 30
            }
        }

        Text {
            visible: Media.available && Media.artUrl === ""
            anchors.verticalCenter: parent.verticalCenter
            text: "󰎆"
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSmall
            color: Media.playing ? Theme.accent : Theme.muted
        }

        Rectangle {
            visible: Media.available
            width: 1
            height: 10
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.rgba(1, 1, 1, 0.16)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: clock.date.toLocaleTimeString(root.locale, "HH:mm")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontRegular
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: clock.date.toLocaleDateString(root.locale, "ddd d MMM")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
            color: Theme.muted
        }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 10
        opacity: (!root.showingNotif && root.osdActive) ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.osdIcon
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontRegular
            color: root.osdTint
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 78
            height: 4
            radius: 2
            color: Qt.rgba(1, 1, 1, 0.14)

            Rectangle {
                height: parent.height
                width: parent.width * root.osdFraction
                radius: 2
                color: root.osdTint
                Behavior on width { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignRight
            text: root.osdLabel
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSmall
            color: Theme.text
        }
    }

    Column {
        id: notifBox
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10
        opacity: root.showingNotif ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

        Item {
            width: parent.width
            implicitHeight: Math.max(40, notifText.implicitHeight)
            height: implicitHeight

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    const def = Notifs.defaultAction(root.notif)
                    if (event.button === Qt.LeftButton && def !== null)
                        Notifs.invoke(def)
                    else
                        Notifs.dismiss()
                }
            }

            ClippingRectangle {
                id: notifAvatar
                readonly property bool hasCustomImage: !root.notifBadge && Boolean(root.notif && root.notif.image)
                width: 40
                height: 40
                radius: 20
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.hover
                border.width: root.notifBadge && root.notifBadge.ring ? 2 : 0
                border.color: root.notifBadge ? root.notifBadge.color : Theme.bad
                Behavior on border.color { ColorAnimation { duration: Theme.durationFast } }

                Image {
                    anchors.fill: parent
                    visible: notifAvatar.hasCustomImage && status === Image.Ready
                    source: notifAvatar.hasCustomImage ? root.notif.image : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 80
                    sourceSize.height: 80
                }

                Text {
                    anchors.centerIn: parent
                    visible: !notifAvatar.hasCustomImage
                    text: root.notifBadge ? root.notifBadge.glyph : "󰂚"
                    font.family: Theme.fontMono
                    font.pixelSize: 18
                    color: root.notifBadge ? root.notifBadge.color : Theme.accent
                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                }
            }

            Column {
                id: notifText
                anchors.left: notifAvatar.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Item {
                    width: parent.width
                    height: notifTitle.implicitHeight

                    Text {
                        id: notifTitle
                        anchors.left: parent.left
                        anchors.right: notifApp.left
                        anchors.rightMargin: 8
                        elide: Text.ElideRight
                        text: root.notif ? (root.notif.summary || root.notif.appName || "Notification") : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontRegular
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    Text {
                        id: notifApp
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.notif ? (root.notif.appName || "") : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLabel
                        color: Theme.muted
                    }
                }

                Text {
                    width: parent.width
                    visible: root.notif && root.notif.body !== ""
                    text: root.notif ? root.notif.body : ""
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                    color: Theme.muted
                }
            }
        }

        Row {
            visible: root.notifButtons.length > 0
            width: parent.width
            spacing: 8

            Repeater {
                model: root.notifButtons

                Rectangle {
                    required property var modelData
                    required property int index
                    width: (parent.width - Math.max(0, root.notifButtons.length - 1) * 8) / Math.max(1, root.notifButtons.length)
                    height: 30
                    radius: 9
                    color: index === 0 ? Theme.accent : Theme.rowHover

                    Text {
                        anchors.centerIn: parent
                        text: modelData.text || ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSmall
                        font.weight: Font.DemiBold
                        color: index === 0 ? Theme.accentText : Theme.text
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifs.invoke(modelData)
                    }
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 2
        opacity: (root.hoverExpanded && !root.showMediaHover) ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleTimeString(root.locale, "HH:mm")
            font.family: Theme.fontFamily
            font.pixelSize: 26
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleDateString(root.locale, "dddd, d MMMM yyyy")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
            color: Theme.muted
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: 16
        opacity: root.showMediaHover ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

        ClippingRectangle {
            id: cover
            width: 68
            height: 68
            radius: 12
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.hover

            Image {
                anchors.fill: parent
                visible: Media.artUrl !== ""
                source: Media.artUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 136
                sourceSize.height: 136
            }

            Text {
                anchors.centerIn: parent
                visible: Media.artUrl === ""
                text: "󰎆"
                font.family: Theme.fontMono
                font.pixelSize: 26
                color: Theme.accent
            }
        }

        Column {
            anchors.left: cover.right
            anchors.leftMargin: 12
            anchors.right: sideClock.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Text {
                width: parent.width
                text: Media.title
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontRegular
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                width: parent.width
                visible: Media.artist !== ""
                text: Media.artist
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
                color: Theme.muted
            }

            Rectangle {
                visible: Media.length > 0
                width: parent.width
                height: 3
                radius: 2
                color: Qt.rgba(1, 1, 1, 0.14)

                Rectangle {
                    height: parent.height
                    width: parent.width * Media.progress
                    radius: 2
                    color: Theme.accent
                }
            }

            Row {
                spacing: 14
                topPadding: 3

                Text {
                    text: "󰒮"
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontLarge
                    color: Media.canPrev ? Theme.text : Theme.muted
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Media.previous()
                    }
                }

                Text {
                    text: Media.playing ? "󰏤" : "󰐊"
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontLarge + 2
                    color: Theme.accent
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Media.toggle()
                    }
                }

                Text {
                    text: "󰒭"
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontLarge
                    color: Media.canNext ? Theme.text : Theme.muted
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Media.next()
                    }
                }
            }
        }

        Column {
            id: sideClock
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                anchors.right: parent.right
                text: clock.date.toLocaleTimeString(root.locale, "HH:mm")
                font.family: Theme.fontFamily
                font.pixelSize: 22
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                anchors.right: parent.right
                text: clock.date.toLocaleDateString(root.locale, "ddd d MMM")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
                color: Theme.muted
            }
        }
    }
}
