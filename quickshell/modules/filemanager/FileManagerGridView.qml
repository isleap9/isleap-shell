import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "FmFormat.js" as Fmt

// Thumbnail card grid. Image files decode asynchronously at card size; every
// other kind shows its Material kind icon. Like the list view, one MouseArea
// handles clicks, double clicks, context menus and drag-to-select marquee.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var items: []
    property int cursorIndex: 0
    property var selectedPaths: []
    property bool searchMode: false

    signal itemClicked(int index, int modifiers)
    signal itemDoubleClicked(int index)
    signal contextRequested(int index, real sceneX, real sceneY)
    signal marqueeChanged(var paths)

    readonly property int gap: 12
    readonly property int minCell: 132
    readonly property int scrollGutter: 18
    readonly property real contentWidth: Math.max(40, width - scrollGutter)
    readonly property int columns: Math.max(1, Math.floor((contentWidth + gap) / (minCell + gap)))
    readonly property int cellWidth: Math.max(48, Math.floor((contentWidth - (columns - 1) * gap) / columns))
    readonly property int cardHeight: Math.round(cellWidth * 0.625)
    readonly property int itemHeight: cardHeight + 28
    readonly property int cellHeight: itemHeight + gap

    property int hoverIndex: -1
    property int pressedIndex: -1
    property bool mouseDown: false
    property bool marqueeActive: false
    property real dragStartX: 0
    property real dragStartY: 0
    property real dragCurrentX: 0
    property real dragCurrentY: 0
    property real pointerY: 0
    property real pressX: 0
    property real pressY: 0
    property int pressIndex: -1
    property int pressModifiers: 0
    property bool dragMoved: false
    property var baseSelection: []

    function reveal(index: int): void {
        if (index >= 0 && index < grid.count)
            grid.positionViewAtIndex(index, GridView.Contain);
    }

    onCursorIndexChanged: reveal(cursorIndex)
    onItemsChanged: Qt.callLater(() => {
        reveal(cursorIndex);
        if (root.hoverIndex >= root.items.length)
            root.hoverIndex = -1;
    })

    function indexAt(x: real, y: real): int {
        if (x < 0 || x > root.contentWidth || y < 0)
            return -1;
        const col = Math.floor(x / (root.cellWidth + root.gap));
        if (col < 0 || col >= root.columns)
            return -1;
        const contentY = y + grid.contentY;
        const row = Math.floor(contentY / root.cellHeight);
        if (row < 0)
            return -1;
        const localY = contentY - row * root.cellHeight;
        if (localY > root.itemHeight)
            return -1;
        const idx = row * root.columns + col;
        return (idx >= 0 && idx < root.items.length) ? idx : -1;
    }

    function clampX(x: real): real {
        return Math.max(0, Math.min(root.contentWidth, x));
    }

    function clampY(y: real): real {
        return Math.max(0, Math.min(root.height, y));
    }

    function marqueePaths(x1: real, y1: real, x2: real, y2: real): var {
        const gridItems = root.items;
        if (gridItems.length === 0)
            return [];
        const minX = Math.min(x1, x2);
        const maxX = Math.max(x1, x2);
        const offsetY = grid.contentY;
        const minY = Math.min(y1, y2) + offsetY;
        const maxY = Math.max(y1, y2) + offsetY;
        const totalRows = Math.ceil(gridItems.length / root.columns);
        const firstRow = Math.max(0, Math.floor(minY / root.cellHeight));
        const lastRow = Math.min(totalRows - 1, Math.floor(maxY / root.cellHeight));
        const found = [];
        for (let r = firstRow; r <= lastRow; r++) {
            const top = r * root.cellHeight;
            const bottom = top + root.itemHeight;
            if (bottom <= minY || top >= maxY)
                continue;
            for (let c = 0; c < root.columns; c++) {
                const idx = r * root.columns + c;
                if (idx >= gridItems.length)
                    break;
                const left = c * (root.cellWidth + root.gap);
                const right = left + root.cellWidth;
                if (right <= minX || left >= maxX)
                    continue;
                found.push(gridItems[idx].path);
            }
        }
        return found;
    }

    function emitMarquee(): void {
        const hits = root.marqueePaths(root.dragStartX, root.dragStartY, root.dragCurrentX, root.dragCurrentY);
        const out = [];
        for (let i = 0; i < root.baseSelection.length; i++)
            out.push(root.baseSelection[i]);
        for (let j = 0; j < hits.length; j++) {
            if (out.indexOf(hits[j]) === -1)
                out.push(hits[j]);
        }
        root.marqueeChanged(out);
    }

    function updateMarquee(x: real, y: real): void {
        root.pointerY = y;
        root.dragCurrentX = root.clampX(x);
        root.dragCurrentY = root.clampY(y);
        root.emitMarquee();
    }

    GridView {
        id: grid

        width: root.contentWidth + root.gap
        height: root.height
        clip: true
        model: root.items
        cellWidth: root.cellWidth + root.gap
        cellHeight: root.cellHeight
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: false
        cacheBuffer: 320
        keyNavigationEnabled: false

        delegate: Item {
            id: cell

            required property var modelData
            required property int index

            readonly property bool selected: root.selectedPaths.indexOf(modelData.path) !== -1
            readonly property bool isCursor: root.cursorIndex === index
            readonly property bool hovered: root.hoverIndex === index && !root.marqueeActive
            readonly property bool pressedState: root.pressedIndex === index && root.mouseDown
            readonly property bool cut: FileManager.clipboardCut && FileManager.clipboardPaths.indexOf(modelData.path) !== -1
            readonly property bool isImage: modelData.kind === "image" && !modelData.broken

            width: root.cellWidth
            height: root.itemHeight
            opacity: cut && !selected && !isCursor ? 0.5 : 1.0

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            StyledRect {
                id: card

                width: parent.width
                height: root.cardHeight
                radius: 16
                color: Colors.surface_container_high
                border.width: (cell.selected || cell.isCursor) ? 2 : 0
                border.color: Colors.primary
                clip: true

                Behavior on border.width {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                RoundedImage {
                    id: thumb

                    anchors.fill: parent
                    anchors.margins: card.border.width > 0 ? 2 : 0
                    visible: cell.isImage
                    radius: card.border.width > 0 ? 14 : 16
                    source: cell.isImage ? Fmt.fileUrl(cell.modelData.path) : ""
                    sourceSize: Qt.size(root.cellWidth * 2, root.cardHeight * 2)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !cell.isImage || thumb.status === Image.Error || thumb.status === Image.Null
                    icon: Fmt.kindIcon(cell.modelData.kind, cell.modelData.isDir, cell.modelData.isSymlink, cell.modelData.broken)
                    size: Math.min(44, Math.round(root.cardHeight * 0.42))
                    color: cell.modelData.broken
                        ? Colors.error
                        : cell.modelData.isDir ? Colors.primary : Colors.on_surface_variant
                }

                StyledRect {
                    visible: cell.selected
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 7
                    anchors.rightMargin: 7
                    width: 24
                    height: 24
                    radius: 12
                    color: Colors.primary

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: "check"
                        size: 15
                        color: Colors.on_primary
                    }
                }

                StateLayer {
                    radius: 16
                    hovered: cell.hovered
                    pressed: cell.pressedState
                }
            }

            Text {
                y: root.cardHeight + 6
                width: parent.width
                height: 20
                text: cell.modelData.name
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
                font.weight: (cell.selected || cell.isCursor) ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                elide: Text.ElideMiddle
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    ScrollBar {
        flickable: grid
        x: root.contentWidth
        width: root.scrollGutter
        height: root.height
        wheelStep: root.cellHeight
        z: 450
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                const idx = root.indexAt(mouse.x, mouse.y);
                const point = root.mapToItem(root.Window.contentItem, mouse.x, mouse.y);
                root.contextRequested(idx, point.x, point.y);
                return;
            }
            if (mouse.button !== Qt.LeftButton)
                return;
            root.pressX = mouse.x;
            root.pressY = mouse.y;
            root.pointerY = mouse.y;
            root.pressModifiers = mouse.modifiers;
            root.pressIndex = root.indexAt(mouse.x, mouse.y);
            root.baseSelection = (mouse.modifiers & Qt.ControlModifier) !== 0 ? root.selectedPaths.slice() : [];
            root.dragMoved = false;
            root.dragStartX = root.clampX(mouse.x);
            root.dragStartY = root.clampY(mouse.y);
            root.dragCurrentX = root.dragStartX;
            root.dragCurrentY = root.dragStartY;
            root.mouseDown = true;
            root.pressedIndex = root.pressIndex;
        }

        onPositionChanged: mouse => {
            if (!area.pressed) {
                root.hoverIndex = root.indexAt(mouse.x, mouse.y);
                return;
            }
            if (!root.mouseDown)
                return;
            root.pointerY = mouse.y;
            if (!root.dragMoved) {
                if (Math.abs(mouse.x - root.pressX) > 6 || Math.abs(mouse.y - root.pressY) > 6) {
                    root.dragMoved = true;
                    root.marqueeActive = true;
                    root.hoverIndex = -1;
                    root.pressedIndex = -1;
                    root.updateMarquee(mouse.x, mouse.y);
                }
                return;
            }
            root.updateMarquee(mouse.x, mouse.y);
        }

        onReleased: mouse => {
            root.mouseDown = false;
            root.pressedIndex = -1;
            if (mouse.button !== Qt.LeftButton)
                return;
            if (root.marqueeActive) {
                root.updateMarquee(mouse.x, mouse.y);
                root.marqueeActive = false;
                root.hoverIndex = root.indexAt(mouse.x, mouse.y);
                return;
            }
            if (!root.dragMoved) {
                if (root.pressIndex >= 0)
                    root.itemClicked(root.pressIndex, root.pressModifiers);
                else
                    root.itemClicked(-1, root.pressModifiers);
            }
            root.hoverIndex = root.indexAt(mouse.x, mouse.y);
        }

        onDoubleClicked: mouse => {
            if (mouse.button !== Qt.LeftButton)
                return;
            const idx = root.indexAt(mouse.x, mouse.y);
            if (idx >= 0)
                root.itemDoubleClicked(idx);
        }

        onExited: {
            if (!area.pressed)
                root.hoverIndex = -1;
        }

        onCanceled: {
            root.mouseDown = false;
            root.marqueeActive = false;
            root.pressedIndex = -1;
            root.hoverIndex = -1;
        }

        onWheel: wheel => {
            const maxY = Math.max(0, grid.contentHeight - grid.height);
            if (maxY <= 0)
                return;
            const dy = wheel.pixelDelta.y !== 0
                ? wheel.pixelDelta.y
                : (wheel.angleDelta.y / 120) * root.cellHeight;
            if (dy === 0)
                return;
            grid.contentY = Math.max(0, Math.min(maxY, grid.contentY - dy));
            root.hoverIndex = root.indexAt(wheel.x, wheel.y);
            wheel.accepted = true;
        }
    }

    Timer {
        id: autoScroll
        interval: 45
        repeat: true
        running: root.marqueeActive && area.pressed
        onTriggered: {
            const margin = 30;
            let delta = 0;
            if (root.pointerY < margin)
                delta = -20;
            else if (root.pointerY > root.height - margin)
                delta = 20;
            if (delta === 0)
                return;
            const maxY = Math.max(0, grid.contentHeight - grid.height);
            const next = Math.max(0, Math.min(maxY, grid.contentY + delta));
            if (next !== grid.contentY) {
                grid.contentY = next;
                root.emitMarquee();
            }
        }
    }

    Item {
        id: marquee

        visible: root.marqueeActive
        z: 500
        x: Math.min(root.dragStartX, root.dragCurrentX)
        y: Math.min(root.dragStartY, root.dragCurrentY)
        width: Math.abs(root.dragCurrentX - root.dragStartX)
        height: Math.abs(root.dragCurrentY - root.dragStartY)

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: Colors.primary
            opacity: 0.14
        }

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: "transparent"
            border.width: 1
            border.color: Colors.primary
            opacity: 0.9
        }
    }
}
