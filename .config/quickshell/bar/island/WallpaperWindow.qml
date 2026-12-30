import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

import "../../theme"
import "../../components"
import "../../services"

// Full-size floating wallpaper gallery using impasto's adaptive palette and
// WallpaperService backend (awww + mpvpaper).
FloatingWindow {
    id: root

    CornerGuard {}

    property bool shown: false
    property string filter: ""
    onFilterChanged: {
        gridScrollAnim.stop()
        grid.targetY = 0
        grid.contentY = 0
    }
    property string selectedFolder: "__all__"

    function toggle(): void {
        root.shown = !root.shown
    }

    readonly property var folders: {
        const counts = ({})
        for (const entry of WallpaperService.collection) {
            const folder = entry.folder ?? ""
            if (folder === "")
                continue
            counts[folder] = (counts[folder] ?? 0) + 1
        }
        return Object.keys(counts)
            .sort((a, b) => a.localeCompare(b))
            .map(name => ({
                id: name,
                label: name.split("/").join(" / "),
                count: counts[name]
            }))
    }

    readonly property var filteredEntries: {
        let base = WallpaperService.collection
        if (root.selectedFolder === "__favourites__")
            base = WallpaperService.favourites
        else if (root.selectedFolder !== "__all__")
            base = base.filter(entry => {
                const own = entry.folder ?? ""
                return own === root.selectedFolder || own.startsWith(`${root.selectedFolder}/`)
            })

        const needle = root.filter.trim().toLowerCase()
        if (needle === "")
            return base
        return base.filter(entry => {
            const name = (entry.name ?? "").toLowerCase()
            const folder = (entry.folder ?? "").toLowerCase()
            return name.includes(needle) || folder.includes(needle)
        })
    }

    function applyRandom(): void {
        if (root.filteredEntries.length === 0)
            return
        let pool = root.filteredEntries
        if (pool.length > 1)
            pool = pool.filter(entry => entry.path !== WallpaperService.chosen)
        const pick = pool[Math.floor(Math.random() * pool.length)]
        if (pick)
            WallpaperService.apply(pick.path)
    }

    title: "Wallpapers"
    implicitWidth: 1200
    implicitHeight: 760
    color: Theme.island
    visible: root.shown

    onVisibleChanged: {
        if (root.visible) {
            WallpaperService.scan()
            searchField.text = ""
            root.filter = ""
            searchField.forceActiveFocus()
        } else if (root.shown) {
            root.shown = false
        }
    }

    Item {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: Tr.t("Wallpapers")
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.fontSizeWidget
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Rectangle {
                    radius: Theme.radiusPill
                    color: Theme.islandSurface
                    implicitWidth: countLabel.implicitWidth + 18
                    implicitHeight: 26

                    Text {
                        id: countLabel

                        anchors.centerIn: parent
                        text: `${root.filteredEntries.length}`
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                        color: Theme.textMuted
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredWidth: 300
                    Layout.preferredHeight: 36
                    radius: Theme.radiusPill
                    color: Theme.islandSurface
                    border.width: searchField.activeFocus ? 1 : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeMedium
                            color: Theme.textMuted
                        }

                        TextInput {
                            id: searchField

                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMedium
                            color: Theme.text
                            clip: true
                            onTextEdited: root.filter = text

                            Keys.onEscapePressed: {
                                if (root.filter === "") {
                                    root.shown = false
                                } else {
                                    text = ""
                                    root.filter = ""
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchField.text === ""
                                text: Tr.t("Search wallpapers or folders…")
                                font: searchField.font
                                color: Theme.textMuted
                            }
                        }
                    }
                }

                PillButton {
                    text: Tr.t("Random")
                    icon: "󰒟"
                    enabled: root.filteredEntries.length > 0
                    onClicked: root.applyRandom()
                }

                IconButton {
                    icon: "󰑐"
                    iconSize: 15
                    onClicked: WallpaperService.scan()
                }

                IconButton {
                    icon: "󰅖"
                    iconSize: 15
                    onClicked: root.shown = false
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16

                Rectangle {
                    Layout.preferredWidth: 220
                    Layout.fillHeight: true
                    radius: Theme.radiusLarge
                    color: Theme.islandSurface

                    ListView {
                        id: folderList

                        property real targetY: 0

                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: false

                        NumberAnimation {
                            id: folderScrollAnim

                            target: folderList
                            property: "contentY"
                            duration: 160
                            easing.type: Easing.OutCubic
                        }

                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                const maxY = Math.max(0, folderList.contentHeight - folderList.height)
                                if (event.pixelDelta.y !== 0) {
                                    folderScrollAnim.stop()
                                    const next = Math.max(0, Math.min(maxY, folderList.contentY - event.pixelDelta.y * 1.8))
                                    folderList.targetY = next
                                    folderList.contentY = next
                                } else {
                                    const base = folderScrollAnim.running ? folderList.targetY : folderList.contentY
                                    const step = (event.angleDelta.y / 120) * 220
                                    folderList.targetY = Math.max(0, Math.min(maxY, base - step))
                                    folderScrollAnim.from = folderList.contentY
                                    folderScrollAnim.to = folderList.targetY
                                    folderScrollAnim.restart()
                                }
                                event.accepted = true
                            }
                        }

                        model: [
                            { id: "__all__", label: Tr.t("All"), count: WallpaperService.collection.length, icon: "󰸉" },
                            { id: "__favourites__", label: Tr.t("Favourites"), count: WallpaperService.favourites.length, icon: "󰋑" }
                        ].concat(root.folders)

                        delegate: Rectangle {
                            id: folderRow

                            required property var modelData
                            required property int index

                            readonly property bool active: root.selectedFolder === folderRow.modelData.id

                            width: folderList.width
                            height: 36
                            radius: Theme.radiusMedium
                            color: folderRow.active
                                ? Theme.accent
                                : folderMouse.containsMouse ? Theme.islandSurfaceHover : "transparent"

                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 8

                                Text {
                                    text: folderRow.modelData.icon ?? "󰉋"
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSizeMedium
                                    color: folderRow.active ? Theme.accentText : Theme.textMuted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: folderRow.modelData.label
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: folderRow.active ? Font.DemiBold : Font.Normal
                                    color: folderRow.active ? Theme.accentText : Theme.text
                                }

                                Text {
                                    text: `${folderRow.modelData.count}`
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeLabel
                                    font.features: { "tnum": 1 }
                                    color: folderRow.active ? Theme.accentText : Theme.textMuted
                                    opacity: folderRow.active ? 0.85 : 0.7
                                }
                            }

                            MouseArea {
                                id: folderMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedFolder = folderRow.modelData.id
                                    gridScrollAnim.stop()
                                    grid.targetY = 0
                                    grid.contentY = 0
                                }
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    GridView {
                        id: grid

                        readonly property int columns: Math.max(2, Math.floor(grid.width / 290))
                        readonly property int gap: 14
                        property real targetY: 0

                        anchors.fill: parent
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        cacheBuffer: 1200
                        interactive: false
                        cellWidth: Math.floor(grid.width / grid.columns)
                        cellHeight: Math.round((cellWidth - gap) * 9 / 16) + 42

                        model: root.filteredEntries

                        NumberAnimation {
                            id: gridScrollAnim

                            target: grid
                            property: "contentY"
                            duration: 180
                            easing.type: Easing.OutCubic
                        }

                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                const maxY = Math.max(0, grid.contentHeight - grid.height)
                                if (event.pixelDelta.y !== 0) {
                                    gridScrollAnim.stop()
                                    const next = Math.max(0, Math.min(maxY, grid.contentY - event.pixelDelta.y * 1.8))
                                    grid.targetY = next
                                    grid.contentY = next
                                } else {
                                    const base = gridScrollAnim.running ? grid.targetY : grid.contentY
                                    const step = (event.angleDelta.y / 120) * 480
                                    grid.targetY = Math.max(0, Math.min(maxY, base - step))
                                    gridScrollAnim.from = grid.contentY
                                    gridScrollAnim.to = grid.targetY
                                    gridScrollAnim.restart()
                                }
                                event.accepted = true
                            }
                        }

                        delegate: Item {
                            id: cell

                            required property var modelData

                            readonly property bool chosen: cell.modelData.path === WallpaperService.chosen
                            readonly property bool favourite: WallpaperService.isFavourite(cell.modelData.path)
                            readonly property bool motion: WallpaperService.isMotion(cell.modelData.path)

                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                id: card

                                anchors.fill: parent
                                anchors.rightMargin: grid.gap
                                anchors.bottomMargin: grid.gap
                                radius: Theme.radiusLarge
                                color: Theme.islandSurface
                                border.width: cell.chosen ? 2 : (cardMouse.containsMouse ? 1 : 0)
                                border.color: cell.chosen ? Theme.accent : Theme.islandBorder

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    spacing: 6

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        ClippingRectangle {
                                            anchors.fill: parent
                                            radius: Theme.radiusMedium
                                            color: Theme.islandSurfaceHover

                                            Image {
                                                anchors.fill: parent
                                                source: `file://${cell.modelData.poster ?? cell.modelData.path}`
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: true
                                                sourceSize.width: 560
                                                sourceSize.height: 315
                                                opacity: status === Image.Ready ? 1 : 0

                                                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
                                            }
                                        }

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.margins: 8
                                            visible: cell.chosen || cell.motion
                                            radius: Theme.radiusPill
                                            color: cell.chosen ? Theme.accent : Qt.rgba(0, 0, 0, 0.65)
                                            implicitWidth: badgeText.implicitWidth + 14
                                            implicitHeight: 22

                                            Text {
                                                id: badgeText

                                                anchors.centerIn: parent
                                                text: cell.chosen ? Tr.t("Active") : Tr.t("Video")
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeLabel
                                                font.weight: Font.DemiBold
                                                color: cell.chosen ? Theme.accentText : "#ffffff"
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 4
                                        Layout.rightMargin: 4
                                        spacing: 8

                                        Text {
                                            Layout.fillWidth: true
                                            text: cell.modelData.name
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: cell.chosen ? Font.DemiBold : Font.Normal
                                            color: cell.chosen ? Theme.accent : Theme.text
                                        }

                                        Text {
                                            visible: (root.selectedFolder === "__all__" || root.selectedFolder === "__favourites__" || root.filter.trim() !== "")
                                                && (cell.modelData.folder ?? "") !== ""
                                            text: cell.modelData.folder ?? ""
                                            elide: Text.ElideLeft
                                            Layout.maximumWidth: 110
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeLabel
                                            color: Theme.textMuted
                                        }
                                    }
                                }

                                MouseArea {
                                    id: cardMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: WallpaperService.apply(cell.modelData.path)
                                }

                                Rectangle {
                                    id: favButton

                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 14
                                    z: 1
                                    width: 28
                                    height: 28
                                    radius: width / 2
                                    color: Qt.rgba(0, 0, 0, favMouse.containsMouse ? 0.8 : 0.55)
                                    opacity: cell.favourite || cardMouse.containsMouse || favMouse.containsMouse ? 1 : 0

                                    Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: cell.favourite ? "󰋑" : "󰋕"
                                        font.family: Theme.fontMono
                                        font.pixelSize: 15
                                        color: cell.favourite ? Theme.accent : "#ffffff"
                                    }

                                    MouseArea {
                                        id: favMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: WallpaperService.toggleFavourite(cell.modelData.path)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.filteredEntries.length === 0
                        text: root.selectedFolder === "__favourites__"
                            ? Tr.t("No favourites yet — click the heart on any wallpaper.")
                            : Tr.t("No matching wallpapers found.")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.textMuted
                    }
                }
            }
        }
    }
}
