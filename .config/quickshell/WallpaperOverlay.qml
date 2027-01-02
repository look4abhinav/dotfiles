import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: root

    property bool open: false
    property string query: ""
    property string selectedFolder: "__all__"
    property int selected: 0

    readonly property int cols: 4

    readonly property var filtered: {
        const q = root.query.trim().toLowerCase()
        return Wallpapers.items.filter(item => {
            if (root.selectedFolder !== "__all__" && item.topFolder !== root.selectedFolder)
                return false
            if (q === "")
                return true
            return item.name.toLowerCase().includes(q)
                || item.folder.toLowerCase().includes(q)
                || item.file.toLowerCase().includes(q)
        })
    }

    function scrollToIndex(idx: int): void {
        if (gridLoader.item)
            gridLoader.item.jumpToIndex(idx)
    }

    function resetScroll(): void {
        if (gridLoader.item)
            gridLoader.item.resetScroll()
    }

    function selectCurrent(): void {
        const idx = root.filtered.findIndex(item => item.path === Wallpapers.current)
        if (idx >= 0) {
            root.selected = idx
            root.scrollToIndex(idx)
        } else {
            root.selected = 0
            root.resetScroll()
        }
    }

    function moveSelection(delta: int): void {
        if (root.filtered.length === 0) return
        root.selected = Math.max(0, Math.min(root.filtered.length - 1, root.selected + delta))
        root.scrollToIndex(root.selected)
    }

    function applySelected(): void {
        const item = root.filtered[root.selected]
        if (!item) return
        root.open = false
        Wallpapers.apply(item.path)
    }

    function applyRandom(): void {
        if (root.filtered.length === 0) return
        let pool = root.filtered
        if (pool.length > 1)
            pool = pool.filter(item => item.path !== Wallpapers.current)
        const pick = pool[Math.floor(Math.random() * pool.length)]
        if (!pick) return
        const idx = root.filtered.findIndex(item => item.path === pick.path)
        if (idx >= 0) {
            root.selected = idx
            root.scrollToIndex(idx)
        }
        Wallpapers.apply(pick.path)
    }

    onOpenChanged: {
        if (root.open) {
            root.query = ""
            root.selectedFolder = "__all__"
            Wallpapers.ensureLoaded()
            root.selectCurrent()
            searchInput.forceActiveFocus()
        }
    }

    onQueryChanged: {
        root.selected = 0
        root.resetScroll()
    }

    onSelectedFolderChanged: {
        root.selected = 0
        root.resetScroll()
    }

    Connections {
        target: Wallpapers
        function onLoadedChanged(): void {
            if (root.open && root.query === "" && root.selectedFolder === "__all__")
                root.selectCurrent()
        }
    }

    visible: root.open
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.44)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "lean-wallpapers"

    Shortcut {
        sequences: ["Escape"]
        context: Qt.WindowShortcut
        enabled: root.open
        onActivated: {
            if (root.query !== "")
                root.query = ""
            else
                root.open = false
        }
    }

    Shortcut {
        sequences: ["Ctrl+R"]
        context: Qt.WindowShortcut
        enabled: root.open
        onActivated: root.applyRandom()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.open = false
    }

    Rectangle {
        id: card
        width: Math.min(1100, parent.width - 80)
        height: Math.min(720, parent.height - 96)
        anchors.centerIn: parent
        radius: 18
        color: Theme.island
        border.width: 1
        border.color: Theme.rim

        MouseArea { anchors.fill: parent }

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            Item {
                width: parent.width
                height: 36

                Row {
                    id: headerLeft
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Text {
                        text: "󰸉"
                        font.family: Theme.fontMono
                        font.pixelSize: 16
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Wallpapers"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLarge
                        font.weight: Font.DemiBold
                        color: Theme.text
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        height: 20
                        width: countLabel.implicitWidth + 12
                        radius: 10
                        color: Theme.rowFill
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            id: countLabel
                            anchors.centerIn: parent
                            text: Wallpapers.loading ? "..." : `${root.filtered.length}`
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontLabel
                            color: Theme.muted
                        }
                    }
                }

                Rectangle {
                    id: searchBox
                    anchors.left: headerLeft.right
                    anchors.leftMargin: 16
                    anchors.right: headerRight.left
                    anchors.rightMargin: 12
                    height: 36
                    radius: 10
                    color: Theme.surface
                    border.width: 1
                    border.color: searchInput.activeFocus ? Theme.accent : Theme.border

                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontRegular
                        color: Theme.text
                        clip: true
                        text: root.query
                        onTextChanged: root.query = text
                        Keys.onReturnPressed: root.applySelected()
                        Keys.onEnterPressed: root.applySelected()
                        Keys.onDownPressed: root.moveSelection(root.cols)
                        Keys.onUpPressed: root.moveSelection(-root.cols)
                        Keys.onTabPressed: root.moveSelection(1)
                        Keys.onBacktabPressed: root.moveSelection(-1)
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_PageDown) {
                                root.moveSelection(root.cols * 3)
                                event.accepted = true
                            } else if (event.key === Qt.Key_PageUp) {
                                root.moveSelection(-root.cols * 3)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Home && searchInput.text === "") {
                                root.selected = 0
                                root.resetScroll()
                                event.accepted = true
                            } else if (event.key === Qt.Key_End && searchInput.text === "" && root.filtered.length > 0) {
                                root.selected = root.filtered.length - 1
                                root.scrollToIndex(root.selected)
                                event.accepted = true
                            }
                        }
                        Keys.onLeftPressed: event => {
                            if (searchInput.text === "")
                                root.moveSelection(-1)
                            else
                                event.accepted = false
                        }
                        Keys.onRightPressed: event => {
                            if (searchInput.text === "")
                                root.moveSelection(1)
                            else
                                event.accepted = false
                        }
                    }

                    Text {
                        visible: searchInput.text === ""
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        text: "Search wallpapers or folders..."
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontRegular
                        color: Theme.muted
                    }
                }

                Row {
                    id: headerRight
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Rectangle {
                        height: 32
                        width: randomRow.implicitWidth + 18
                        radius: 9
                        color: randomMouse.containsMouse ? Theme.rowHover : Theme.rowFill
                        border.width: 1
                        border.color: Theme.rim

                        Row {
                            id: randomRow
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: "󰒟"
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                                color: Theme.accent
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "Random"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSmall
                                font.weight: Font.Medium
                                color: Theme.text
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: randomMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applyRandom()
                        }
                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 9
                        color: refreshMouse.containsMouse ? Theme.rowHover : Theme.rowFill
                        border.width: 1
                        border.color: Theme.rim

                        Text {
                            anchors.centerIn: parent
                            text: "󰑐"
                            font.family: Theme.fontMono
                            font.pixelSize: 14
                            color: refreshMouse.containsMouse ? Theme.text : Theme.muted
                        }

                        MouseArea {
                            id: refreshMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Wallpapers.refresh()
                        }
                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 9
                        color: closeMouse.containsMouse ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.22) : Theme.rowFill
                        border.width: 1
                        border.color: Theme.rim

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: Theme.fontMono
                            font.pixelSize: 14
                            color: closeMouse.containsMouse ? Theme.bad : Theme.muted
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.open = false
                        }
                    }
                }
            }

            Flickable {
                id: chipBar
                property real targetX: 0
                width: parent.width
                height: 30
                contentWidth: chipRow.implicitWidth
                contentHeight: height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                NumberAnimation {
                    id: chipScrollAnim
                    target: chipBar
                    property: "contentX"
                    duration: 150
                    easing.type: Easing.OutCubic
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        const maxX = Math.max(0, chipBar.contentWidth - chipBar.width)
                        const px = event.pixelDelta.x !== 0 ? event.pixelDelta.x : event.pixelDelta.y
                        if (px !== 0) {
                            chipScrollAnim.stop()
                            const next = Math.max(0, Math.min(maxX, chipBar.contentX - px * 2.0))
                            chipBar.targetX = next
                            chipBar.contentX = next
                        } else {
                            const angle = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y
                            const base = chipScrollAnim.running ? chipBar.targetX : chipBar.contentX
                            const next = Math.max(0, Math.min(maxX, base - (angle / 120) * 260))
                            chipBar.targetX = next
                            chipScrollAnim.from = chipBar.contentX
                            chipScrollAnim.to = next
                            chipScrollAnim.restart()
                        }
                        event.accepted = true
                    }
                }

                Row {
                    id: chipRow
                    spacing: 6
                    height: parent.height

                    Repeater {
                        model: [{ name: "__all__", label: "All", count: Wallpapers.items.length }]
                            .concat(Wallpapers.folders.map(f => ({ name: f.name, label: f.name, count: f.count })))

                        Rectangle {
                            id: chip
                            required property var modelData
                            readonly property bool active: root.selectedFolder === chip.modelData.name
                            height: 28
                            width: chipText.implicitWidth + 20
                            radius: 14
                            color: chip.active
                                ? Theme.accent
                                : (chipMouse.containsMouse ? Theme.rowHover : Theme.rowFill)
                            border.width: chip.active ? 0 : 1
                            border.color: Theme.rim

                            Text {
                                id: chipText
                                anchors.centerIn: parent
                                text: `${chip.modelData.label}  ${chip.modelData.count}`
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSmall
                                font.weight: chip.active ? Font.DemiBold : Font.Normal
                                color: chip.active ? Theme.accentText : Theme.muted
                            }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectedFolder = chip.modelData.name
                            }
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: parent.height - 158

                Text {
                    visible: !Wallpapers.loading && root.filtered.length === 0
                    anchors.centerIn: parent
                    text: Wallpapers.directory === ""
                        ? "No wallpaper folder found (expected ~/Nextcloud/Wallpapers)"
                        : "No matching wallpapers"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMedium
                    color: Theme.muted
                }

                Loader {
                    id: gridLoader
                    anchors.fill: parent
                    active: root.open
                    sourceComponent: gridComponent
                }

                Component {
                    id: gridComponent

                    GridView {
                        id: grid
                        property real targetY: 0

                        function resetScroll(): void {
                            gridScrollAnim.stop()
                            grid.targetY = 0
                            grid.contentY = 0
                        }

                        function jumpToIndex(idx: int): void {
                            gridScrollAnim.stop()
                            grid.positionViewAtIndex(idx, GridView.Contain)
                            grid.targetY = grid.contentY
                        }

                        function scrollToFraction(fraction: real): void {
                            gridScrollAnim.stop()
                            const maxY = Math.max(0, grid.contentHeight - grid.height)
                            const next = Math.max(0, Math.min(maxY, fraction * maxY))
                            grid.targetY = next
                            grid.contentY = next
                        }

                        anchors.fill: parent
                        anchors.rightMargin: 12
                        clip: true
                        cacheBuffer: 600
                        interactive: false
                        boundsBehavior: Flickable.StopAtBounds
                        cellWidth: Math.floor(grid.width / root.cols)
                        cellHeight: Math.round((cellWidth - 12) * 0.6) + 34
                        model: root.filtered

                        NumberAnimation {
                            id: gridScrollAnim
                            target: grid
                            property: "contentY"
                            duration: 160
                            easing.type: Easing.OutCubic
                        }

                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                const maxY = Math.max(0, grid.contentHeight - grid.height)
                                if (event.pixelDelta.y !== 0) {
                                    gridScrollAnim.stop()
                                    const next = Math.max(0, Math.min(maxY, grid.contentY - event.pixelDelta.y * 2.4))
                                    grid.targetY = next
                                    grid.contentY = next
                                } else {
                                    const base = gridScrollAnim.running ? grid.targetY : grid.contentY
                                    const step = (event.angleDelta.y / 120) * 520
                                    grid.targetY = Math.max(0, Math.min(maxY, base - step))
                                    gridScrollAnim.from = grid.contentY
                                    gridScrollAnim.to = grid.targetY
                                    gridScrollAnim.restart()
                                }
                                event.accepted = true
                            }
                        }

                        onCountChanged: {
                            if (root.selected >= count)
                                root.selected = Math.max(0, count - 1)
                        }

                        delegate: Item {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property string itemKey: tile.modelData.key
                            readonly property bool isCurrent: tile.modelData.path === Wallpapers.current
                            readonly property bool isSelected: tile.index === root.selected
                            property string thumbUrl: ""

                            function syncThumb(): void {
                                const cached = Wallpapers.thumbUrlIfCached(tile.itemKey)
                                if (cached !== "") {
                                    tile.thumbUrl = cached
                                } else {
                                    tile.thumbUrl = ""
                                    Wallpapers.requestThumb(tile.itemKey, tile.modelData.path)
                                }
                            }

                            onItemKeyChanged: tile.syncThumb()
                            Component.onCompleted: tile.syncThumb()

                            Connections {
                                target: Wallpapers
                                function onThumbReady(key: string): void {
                                    if (key === tile.itemKey)
                                        tile.thumbUrl = Wallpapers.fileUrl(Wallpapers.thumbPathForKey(key))
                                }
                            }

                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                id: tileCard
                                anchors.fill: parent
                                anchors.margins: 6
                                radius: 12
                                color: tileMouse.containsMouse || tile.isSelected
                                    ? Theme.rowHover
                                    : Theme.surface
                                border.width: tile.isCurrent || tile.isSelected ? 2 : 1
                                border.color: tile.isCurrent
                                    ? Theme.accent
                                    : (tile.isSelected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.7) : Theme.rim)

                                ClippingRectangle {
                                    id: thumbClip
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: 4
                                    height: parent.height - 32
                                    radius: 8
                                    color: Theme.hover

                                    Image {
                                        anchors.fill: parent
                                        source: tile.thumbUrl
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        opacity: status === Image.Ready ? 1 : 0

                                        Behavior on opacity {
                                            NumberAnimation { duration: 140 }
                                        }
                                    }

                                    Rectangle {
                                        visible: tile.isCurrent
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 6
                                        width: 22
                                        height: 22
                                        radius: 11
                                        color: Theme.accent

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰄬"
                                            font.family: Theme.fontMono
                                            font.pixelSize: 12
                                            color: Theme.accentText
                                        }
                                    }
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    anchors.bottomMargin: 6
                                    elide: Text.ElideRight
                                    text: tile.modelData.name
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSmall
                                    font.weight: tile.isCurrent || tile.isSelected ? Font.DemiBold : Font.Normal
                                    color: tile.isCurrent || tile.isSelected ? Theme.text : Theme.muted
                                }

                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.selected = tile.index
                                    onClicked: {
                                        root.selected = tile.index
                                        root.applySelected()
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    id: scrollTrack
                    readonly property var g: gridLoader.item
                    visible: g !== null && g.contentHeight > g.height
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 10

                    Rectangle {
                        id: scrollbar
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: scrollMouse.containsMouse || scrollMouse.pressed ? 6 : 4
                        radius: width / 2
                        color: scrollMouse.containsMouse || scrollMouse.pressed
                            ? Theme.accent
                            : Qt.rgba(Theme.muted.r, Theme.muted.g, Theme.muted.b, 0.45)
                        height: scrollTrack.g
                            ? Math.max(32, scrollTrack.height * (scrollTrack.g.height / Math.max(1, scrollTrack.g.contentHeight)))
                            : 0
                        y: scrollTrack.g
                            ? Math.max(0, Math.min(
                                scrollTrack.height - height,
                                (scrollTrack.g.contentY / Math.max(1, scrollTrack.g.contentHeight - scrollTrack.g.height)) * (scrollTrack.height - height)
                            ))
                            : 0
                    }

                    MouseArea {
                        id: scrollMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        function seek(posY: real): void {
                            if (!scrollTrack.g) return
                            const usable = Math.max(1, scrollTrack.height - scrollbar.height)
                            scrollTrack.g.scrollToFraction((posY - scrollbar.height / 2) / usable)
                        }
                        onPressed: mouse => seek(mouse.y)
                        onPositionChanged: mouse => {
                            if (pressed) seek(mouse.y)
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: 28

                Row {
                    id: themeLabelRow
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        text: "󰏘"
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Theme"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSmall
                        font.weight: Font.Medium
                        color: Theme.muted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Flickable {
                    id: themeBar
                    anchors.left: themeLabelRow.right
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 28
                    contentWidth: themeRow.implicitWidth
                    contentHeight: height
                    clip: true
                    interactive: contentWidth > width
                    boundsBehavior: Flickable.StopAtBounds

                    Row {
                        id: themeRow
                        spacing: 6
                        height: parent.height

                        Repeater {
                            model: Theme.listPalettes()

                            Rectangle {
                                id: themeChip
                                required property string modelData
                                readonly property var palette: Theme.palettes[themeChip.modelData]
                                readonly property bool active: Theme.paletteId === themeChip.modelData
                                height: 26
                                width: themeChipContent.implicitWidth + 18
                                radius: 13
                                anchors.verticalCenter: parent.verticalCenter
                                color: themeChip.active
                                    ? Theme.accent
                                    : (themeMouse.containsMouse ? Theme.rowHover : Theme.rowFill)
                                border.width: themeChip.active ? 0 : 1
                                border.color: themeMouse.containsMouse ? themeChip.palette.accent : Theme.rim

                                Row {
                                    id: themeChipContent
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Rectangle {
                                        width: 9
                                        height: 9
                                        radius: 5
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: themeChip.active ? Theme.accentText : themeChip.palette.accent
                                        border.width: themeChip.active ? 0 : 1
                                        border.color: Qt.rgba(1, 1, 1, 0.22)
                                    }

                                    Text {
                                        text: themeChip.palette.name
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSmall
                                        font.weight: themeChip.active ? Font.DemiBold : Font.Normal
                                        color: themeChip.active ? Theme.accentText : Theme.text
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    id: themeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Theme.setPalette(themeChip.modelData)
                                        searchInput.forceActiveFocus()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Enter apply   Arrows navigate   Ctrl+R random   Esc close"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontLabel
                color: Theme.muted
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
