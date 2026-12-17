import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../services/LauncherSearch.js" as Search

// Wallpaper picker grid shown inside the launcher. Cards are decoded at
// thumbnail size only, navigate in 2D with the arrow keys and show a 4-color
// Matugen palette preview for the hovered/selected image.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property bool active: false
    property string query: ""
    property int selectedIndex: 0
    property bool fuzzy: screenCfg.launcher.useFuzzy.wallpapers
    property bool _initialSelectPending: false

    signal activated

    readonly property int columns: Math.max(1, screenCfg.launcher.wallpapers.columns || 4)
    readonly property int visibleRows: Math.max(1, screenCfg.launcher.wallpapers.rows || 2)
    readonly property real gap: 12
    readonly property real aspectRatio: root.parseAspect(screenCfg.launcher.wallpapers.aspect)
    readonly property real cardWidth: Math.max(1, (width - root.gap * (root.columns - 1)) / root.columns)
    readonly property real cardHeight: Math.max(1, root.cardWidth / root.aspectRatio)
    readonly property real itemHeight: root.cardHeight + 6 + 20
    readonly property real cellWidth: root.cardWidth + root.gap
    readonly property real cellHeight: root.itemHeight + root.gap

    readonly property var items: {
        const source = Wallpapers.images ?? [];
        return root.buildItems(source, root.query);
    }
    implicitWidth: 0
    implicitHeight: root.cellHeight * root.visibleRows

    onActiveChanged: {
        if (active) {
            root._initialSelectPending = true;
            root.applyInitialSelection();
            root.updatePreview();
        } else {
            root._initialSelectPending = false;
        }
    }

    onQueryChanged: {
        root._initialSelectPending = false;
        root.selectedIndex = 0;
        Qt.callLater(() => {
            flick.positionViewAtBeginning();
            root.updatePreview();
        });
    }

    onItemsChanged: {
        if (root.active && root._initialSelectPending) {
            root.applyInitialSelection();
            return;
        }
        if (root.selectedIndex >= root.items.length)
            root.selectedIndex = Math.max(0, root.items.length - 1);
        if (root.selectedIndex < 0)
            root.selectedIndex = 0;
        root.updatePreview();
    }

    onSelectedIndexChanged: {
        if (flick.count > 0)
            flick.positionViewAtIndex(Math.min(root.selectedIndex, flick.count - 1), GridView.Contain);
        root.updatePreview();
    }

    function parseAspect(value: string): real {
        const parts = String(value || "16:10").split(":");
        const a = parseFloat(parts[0]);
        const b = parseFloat(parts[1]);
        return a > 0 && b > 0 ? a / b : 1.6;
    }

    function buildItems(source, query): var {
        const list = [{
            kind: "random",
            key: "random",
            path: "",
            name: "Random",
            url: ""
        }];
        const needle = String(query || "").trim();
        const entries = [];
        for (let i = 0; i < source.length; i++) {
            const path = source[i];
            const name = Wallpapers.baseName(path);
            const score = Search.scoreText(name, needle, root.fuzzy);
            if (score < 0)
                continue;
            entries.push({ path: path, name: name, score: score, index: i });
        }
        if (needle !== "")
            entries.sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
        for (const entry of entries) {
            list.push({
                kind: "image",
                key: entry.path,
                path: entry.path,
                name: entry.name,
                url: Wallpapers.urlFor(entry.path)
            });
        }
        return list;
    }

    function currentIndex(): int {
        const raw = String(screenCfg.appearance.wallpaper || "");
        if (raw === "")
            return 0;
        const local = Wallpapers.toLocalPath(raw);
        for (let i = 0; i < root.items.length; i++) {
            const item = root.items[i];
            if (item.kind === "image" && (item.path === raw || item.path === local))
                return i;
        }
        return 0;
    }

    function applyInitialSelection(): void {
        if (!root.active)
            return;
        const source = Wallpapers.images ?? [];
        if (source.length === 0)
            return;
        root._initialSelectPending = false;
        if (root.query.trim() !== "") {
            root.selectedIndex = 0;
            Qt.callLater(() => flick.positionViewAtBeginning());
            root.updatePreview();
            return;
        }
        root.selectedIndex = root.currentIndex();
        Qt.callLater(() => root.ensureSelected());
        root.updatePreview();
    }

    function ensureSelected(): void {
        if (flick.count > 0)
            flick.positionViewAtIndex(Math.min(root.selectedIndex, flick.count - 1), GridView.Contain);
    }

    function reset(): void {
        root._initialSelectPending = true;
        root.selectedIndex = 0;
        flick.contentY = 0;
        if (root.active)
            root.applyInitialSelection();
        else
            root.updatePreview();
    }

    function updatePreview(): void {
        if (!root.active) {
            Wallpapers.requestPalette("");
            return;
        }
        const item = root.items[root.selectedIndex];
        if (!item || item.kind !== "image" || !screenCfg.launcher.wallpapers.showPalettePreview) {
            Wallpapers.requestPalette("");
            return;
        }
        Wallpapers.requestPalette(item.path);
    }

    function move(dx: int, dy: int): void {
        const count = root.items.length;
        if (count === 0)
            return;
        const col = root.selectedIndex % root.columns;
        const row = Math.floor(root.selectedIndex / root.columns);
        const maxRow = Math.floor((count - 1) / root.columns);
        const nextRow = Math.max(0, Math.min(maxRow, row + dy));
        const nextCol = Math.max(0, Math.min(root.columns - 1, col + dx));
        let next = nextRow * root.columns + nextCol;
        if (next >= count)
            next = count - 1;
        if (next < 0)
            next = 0;
        root.selectedIndex = next;
    }

    function activateIndex(index: int): bool {
        const item = root.items[index];
        if (!item)
            return false;
        if (item.kind === "random") {
            if (Wallpapers.images.length === 0)
                return false;
            Wallpapers.applyRandom();
        } else {
            Wallpapers.apply(item.path);
        }
        root.activated();
        return true;
    }

    function activateSelected(): bool {
        return root.activateIndex(root.selectedIndex);
    }

    GridView {
        id: flick

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.width + root.gap
        visible: Wallpapers.images.length > 0
        clip: true
        model: root.items
        cellWidth: root.cellWidth
        cellHeight: root.cellHeight
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        cacheBuffer: 240
        keyNavigationEnabled: false

        delegate: Item {
            id: cell

            required property var modelData
            required property int index

            readonly property bool selected: root.selectedIndex === index
            readonly property bool isRandom: modelData.kind === "random"
            readonly property bool showPalette: selected && !isRandom
                && screenCfg.launcher.wallpapers.showPalettePreview
                && Wallpapers.previewPath === modelData.path
                && Wallpapers.previewColors.length === 4

            width: root.cardWidth
            height: root.itemHeight
            scale: cell.selected ? 1 : (mouse.containsMouse ? 0.985 : 0.97)
            opacity: cell.selected || mouse.containsMouse ? 1 : 0.94

            Behavior on scale {
                Anim {
                    type: Anim.DefaultSpatial
                }
            }
            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            StyledRect {
                id: card

                width: parent.width
                height: root.cardHeight
                radius: 20
                color: Colors.surface_container_high
                border.width: cell.selected ? 2 : 0
                border.color: Colors.primary
                clip: true

                Behavior on border.width {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                Item {
                    id: imageArea
                    anchors.fill: parent
                    anchors.margins: cell.selected ? 2 : 0
                    visible: !cell.isRandom

                    RoundedImage {
                        anchors.fill: parent
                        radius: cell.selected ? 18 : 20
                        source: cell.isRandom ? "" : cell.modelData.url
                        sourceSize: Qt.size(480, 300)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        smooth: true
                    }
                }

                Column {
                    anchors.centerIn: parent
                    visible: cell.isRandom
                    spacing: 6

                    StyledRect {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 52
                        height: 52
                        radius: 26
                        color: Colors.primary_container

                        MaterialIcon {
                            anchors.centerIn: parent
                            icon: "shuffle"
                            size: 26
                            color: Colors.on_primary_container
                        }
                    }
                }

                Row {
                    id: paletteStrip

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 10
                    width: parent.width - 28
                    height: 6
                    spacing: 3
                    visible: opacity > 0
                    opacity: cell.showPalette ? 1 : 0

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }

                    Repeater {
                        model: cell.showPalette ? Wallpapers.previewColors : []

                        Rectangle {
                            required property string modelData

                            width: (paletteStrip.width - paletteStrip.spacing * 3) / 4
                            height: paletteStrip.height
                            radius: 3
                            color: modelData
                        }
                    }
                }

                StyledRect {
                    visible: opacity > 0.001
                    opacity: cell.selected ? 1 : 0
                    scale: cell.selected ? 1 : 0.7
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 8
                    anchors.rightMargin: 8
                    width: 26
                    height: 26
                    radius: 13
                    color: Colors.primary

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                    Behavior on scale {
                        Anim {
                            type: Anim.FastSpatial
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: "check"
                        size: 16
                        color: Colors.on_primary
                    }
                }

                StateLayer {
                    radius: 20
                    hovered: mouse.containsMouse
                    pressed: mouse.pressed
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = cell.index
                    onClicked: root.activateIndex(cell.index)
                }
            }

            Text {
                y: card.height + 6
                width: parent.width
                height: 20
                text: cell.isRandom ? "Random" : cell.modelData.name
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: 13
                font.weight: cell.selected ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                elide: Text.ElideMiddle
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 40
        visible: Wallpapers.images.length === 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: Wallpapers.listing
            ? "Scanning wallpaper folder…"
            : "No wallpapers in\n" + Wallpapers.folder
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
    }
}
