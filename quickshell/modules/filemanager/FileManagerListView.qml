import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "FmFormat.js" as Fmt

// Column list view: Name / Size / Modified with clickable headers, cursor
// highlight, Ctrl/Shift multi-selection and drag-to-select marquee. A single
// MouseArea handles clicks, double clicks, right-click menus and rubber-band
// selection, so drags that start on an item select instead of flicking.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var items: []
    property int cursorIndex: 0
    property var selectedPaths: []
    property bool searchMode: false
    property string sortBy: "name"
    property bool sortDescending: false

    signal itemClicked(int index, int modifiers)
    signal itemDoubleClicked(int index)
    signal sortRequested(string field)
    signal contextRequested(int index, real sceneX, real sceneY)
    signal marqueeChanged(var paths)

    readonly property bool compact: width < 520
    readonly property int headerHeight: 34
    readonly property int rowHeight: 48
    readonly property int nameX: 54
    readonly property int sizeWidth: 84
    readonly property int modWidth: 136
    readonly property int rightPad: 12
    readonly property int scrollGutter: 18
    readonly property real contentWidth: Math.max(40, width - scrollGutter)
    readonly property real sizeX: contentWidth - rightPad - modWidth - sizeWidth
    readonly property real modX: contentWidth - rightPad - modWidth
    readonly property real nameWidth: Math.max(60, compact ? contentWidth - nameX - 12 : sizeX - nameX - 8)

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
        if (index >= 0 && index < list.count)
            list.positionViewAtIndex(index, ListView.Contain);
    }

    onCursorIndexChanged: reveal(cursorIndex)
    onItemsChanged: Qt.callLater(() => {
        reveal(cursorIndex);
        if (root.hoverIndex >= root.items.length)
            root.hoverIndex = -1;
    })

    function indexAt(x: real, y: real): int {
        if (x < 0 || x > root.contentWidth || y < 0 || y >= contentArea.height)
            return -1;
        const idx = Math.floor((y + list.contentY) / root.rowHeight);
        return (idx >= 0 && idx < root.items.length) ? idx : -1;
    }

    function clampX(x: real): real {
        return Math.max(0, Math.min(root.contentWidth, x));
    }

    function clampY(y: real): real {
        return Math.max(0, Math.min(contentArea.height, y));
    }

    function marqueePaths(x1: real, y1: real, x2: real, y2: real): var {
        const listItems = root.items;
        if (listItems.length === 0)
            return [];
        const offsetY = list.contentY;
        const minY = Math.min(y1, y2) + offsetY;
        const maxY = Math.max(y1, y2) + offsetY;
        const start = Math.max(0, Math.floor(minY / root.rowHeight));
        const end = Math.min(listItems.length - 1, Math.floor(maxY / root.rowHeight));
        const found = [];
        for (let i = start; i <= end; i++) {
            const top = i * root.rowHeight;
            const bottom = top + root.rowHeight;
            if (bottom > minY && top < maxY)
                found.push(listItems[i].path);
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

    // ---- Column headers ----------------------------------------------------
    component HeaderCell: Item {
        id: cell

        required property string field
        required property string label
        property bool alignRight: false
        readonly property bool active: root.sortBy === cell.field

        signal clicked

        StyledRect {
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: 3
            radius: 10
            color: cellMouse.containsMouse ? Colors.surface_container_high : "transparent"

            Behavior on color {
                CAnim {}
            }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: cell.alignRight ? parent.right : undefined
            anchors.left: cell.alignRight ? undefined : parent.left
            anchors.leftMargin: cell.alignRight ? 0 : 10
            anchors.rightMargin: cell.alignRight ? 4 : 0
            layoutDirection: cell.alignRight ? Qt.RightToLeft : Qt.LeftToRight
            spacing: 3

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: cell.label
                color: cell.active ? Colors.primary : (cellMouse.containsMouse ? Colors.on_surface : Colors.on_surface_variant)
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                font.weight: Font.Medium
            }

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: cell.active
                icon: root.sortDescending ? "arrow_downward" : "arrow_upward"
                size: 14
                color: Colors.primary
            }
        }

        MouseArea {
            id: cellMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cell.clicked()
        }
    }

    Item {
        id: header

        width: root.contentWidth
        height: root.headerHeight

        HeaderCell {
            x: 0
            width: root.compact ? root.contentWidth : root.sizeX
            height: parent.height
            field: "name"
            label: "Name"
            onClicked: root.sortRequested("name")
        }
        HeaderCell {
            visible: !root.compact
            x: root.sizeX
            width: root.sizeWidth
            height: parent.height
            field: "size"
            label: "Size"
            alignRight: true
            onClicked: root.sortRequested("size")
        }
        HeaderCell {
            visible: !root.compact
            x: root.modX
            width: root.modWidth
            height: parent.height
            field: "modified"
            label: "Modified"
            onClicked: root.sortRequested("modified")
        }
    }

    // ---- Rows, scrollbar, mouse and marquee --------------------------------
    Item {
        id: contentArea

        y: root.headerHeight
        width: root.width
        height: Math.max(0, root.height - root.headerHeight)

        ListView {
            id: list

            width: root.contentWidth
            height: parent.height
            clip: true
            model: root.items
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            interactive: false
            cacheBuffer: 480
            keyNavigationEnabled: false

            delegate: Item {
                id: row

                required property var modelData
                required property int index

                readonly property bool selected: root.selectedPaths.indexOf(modelData.path) !== -1
                readonly property bool isCursor: root.cursorIndex === index
                readonly property bool hovered: root.hoverIndex === index && !root.marqueeActive
                readonly property bool pressedState: root.pressedIndex === index && root.mouseDown
                readonly property bool cut: FileManager.clipboardCut && FileManager.clipboardPaths.indexOf(modelData.path) !== -1
                readonly property string relFolder: Fmt.parentOfRel(modelData.rel)

                width: list.width
                height: root.rowHeight
                opacity: cut && !selected && !isCursor ? 0.5 : 1.0

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                StyledRect {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    anchors.topMargin: 1
                    anchors.bottomMargin: 1
                    radius: 12
                    color: row.selected
                        ? Colors.secondary_container
                        : (row.isCursor || row.hovered)
                            ? Colors.surface_container_high
                            : "transparent"

                    Behavior on color {
                        CAnim {}
                    }
                }

                StyledRect {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: 16
                    color: row.selected ? Colors.surface_container_highest : Colors.surface_container_high

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: Fmt.kindIcon(row.modelData.kind, row.modelData.isDir, row.modelData.isSymlink, row.modelData.broken)
                        size: 18
                        color: row.selected
                            ? Colors.on_secondary_container
                            : row.modelData.broken
                                ? Colors.error
                                : row.modelData.isDir ? Colors.primary : Colors.on_surface_variant
                    }
                }

                Item {
                    x: root.nameX
                    width: root.nameWidth
                    height: nameText.implicitHeight + (subtitle.visible ? subtitle.implicitHeight + 1 : 0)
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: nameText
                        width: parent.width
                        text: row.modelData.name
                        color: row.selected ? Colors.on_secondary_container : Colors.on_surface
                        elide: Text.ElideRight
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.body
                        font.weight: row.modelData.isDir ? Font.Medium : Font.Normal
                    }

                    Text {
                        id: subtitle
                        visible: root.searchMode && row.relFolder.length > 0
                        y: nameText.implicitHeight + 1
                        width: parent.width
                        text: "in " + row.relFolder
                        color: row.selected ? Colors.on_secondary_container : Colors.on_surface_variant
                        opacity: row.selected ? 0.75 : 1
                        elide: Text.ElideMiddle
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: 11
                    }
                }

                Text {
                    visible: !root.compact
                    x: root.sizeX
                    width: root.sizeWidth - 8
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    text: row.modelData.isDir ? "—" : Fmt.formatSize(row.modelData.size)
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface_variant
                    opacity: row.selected ? 0.75 : 1
                    elide: Text.ElideRight
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                }

                Text {
                    visible: !root.compact
                    x: root.modX
                    width: root.modWidth - 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: Fmt.formatDate(row.modelData.mtime)
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface_variant
                    opacity: row.selected ? 0.75 : 1
                    elide: Text.ElideRight
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                }

                StateLayer {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    anchors.topMargin: 1
                    anchors.bottomMargin: 1
                    radius: 12
                    hovered: row.hovered
                    pressed: row.pressedState
                }
            }
        }

        ScrollBar {
            id: scrollBar
            flickable: list
            x: root.contentWidth
            y: 0
            width: root.scrollGutter
            height: contentArea.height
            wheelStep: root.rowHeight * 3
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
                    const point = root.mapToItem(root.Window.contentItem, mouse.x, mouse.y + root.headerHeight);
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
                const maxY = Math.max(0, list.contentHeight - list.height);
                if (maxY <= 0)
                    return;
                const dy = wheel.pixelDelta.y !== 0
                    ? wheel.pixelDelta.y
                    : (wheel.angleDelta.y / 120) * root.rowHeight * 3;
                if (dy === 0)
                    return;
                list.contentY = Math.max(0, Math.min(maxY, list.contentY - dy));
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
                    delta = -18;
                else if (root.pointerY > contentArea.height - margin)
                    delta = 18;
                if (delta === 0)
                    return;
                const maxY = Math.max(0, list.contentHeight - list.height);
                const next = Math.max(0, Math.min(maxY, list.contentY + delta));
                if (next !== list.contentY) {
                    list.contentY = next;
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
}
