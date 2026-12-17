pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.services

// Launcher content: result list on top, filter chips, search field at bottom.
// Intrinsic height drives the DrawerHost launcher drawer height.
Item {
    id: root

    property bool active: false
    property string category: "All"
    property int selectedIndex: 0

    readonly property int rowHeight: 64
    readonly property int searchHeight: 64
    readonly property int chipsHeight: 36
    readonly property int groupGap: 8
    readonly property int maxVisibleRows: Math.max(1, Config.launcher.maxResults || 4)
    readonly property var categories: ["All", "Apps", "Actions", "Clipboard", "Wallpapers"]
    readonly property var prefixInfo: Apps.prefixInfo(search.text)
    readonly property bool wallpaperMode: root.prefixInfo.mode === "wallpaper"
        || (root.category === "Wallpapers" && root.prefixInfo.mode === "")
    readonly property string wallpaperQuery: root.prefixInfo.mode === "wallpaper"
        ? root.prefixInfo.rest
        : (root.category === "Wallpapers" ? search.text : "")
    readonly property int expandedWidth: 1040

    readonly property var results: {
        const revision = Apps.applications.length; // re-evaluate once desktop entries load
        if (root.wallpaperMode)
            return [];
        return Apps.resultsFor(search.text, root.category, 1000);
    }
    readonly property int rowsCount: Math.max(1, Math.min(results.length, root.maxVisibleRows))
    readonly property int listHeight: rowsCount * rowHeight
    readonly property int contentHeight: root.wallpaperMode ? wallpaperGrid.implicitHeight : root.listHeight
    readonly property bool overflow: results.length > root.maxVisibleRows

    readonly property int chipsBlock: Config.launcher.showChips ? root.groupGap + root.chipsHeight : 0

    implicitWidth: (root.wallpaperMode ? root.expandedWidth : Config.drawers.launcherWidth) - 24
    implicitHeight: root.contentHeight + chipsBlock + groupGap + searchHeight

    onResultsChanged: {
        if (results.length === 0)
            selectedIndex = 0;
        else if (selectedIndex >= results.length)
            selectedIndex = results.length - 1;
        else if (selectedIndex < 0)
            selectedIndex = 0;
        Qt.callLater(() => {
            if (list.count > 0)
                list.positionViewAtIndex(Math.min(root.selectedIndex, list.count - 1), ListView.Contain);
        });
    }

    onSelectedIndexChanged: {
        if (list.count > 0)
            list.positionViewAtIndex(Math.min(root.selectedIndex, list.count - 1), ListView.Contain);
    }

    onActiveChanged: {
        if (active) {
            reset();
            search.forceActiveFocus();
        }
    }

    onWallpaperModeChanged: {
        if (root.wallpaperMode)
            Wallpapers.refresh();
    }

    Component.onCompleted: {
        if (active)
            search.forceActiveFocus();
    }

    function reset(): void {
        search.text = "";
        category = "All";
        selectedIndex = 0;
        wallpaperGrid.reset();
    }

    function setCategory(name: string): void {
        category = name;
        if (name !== "Wallpapers" && root.wallpaperPrefixActive())
            search.text = "";
        selectedIndex = 0;
        if (name === "Wallpapers") {
            Wallpapers.refresh();
            wallpaperGrid.reset();
        }
        search.forceActiveFocus();
    }

    function wallpaperPrefixActive(): bool {
        return root.prefixInfo.mode === "wallpaper";
    }

    function moveGrid(dx: int, dy: int): void {
        wallpaperGrid.move(dx, dy);
    }

    function activateCurrent(): void {
        if (root.wallpaperMode) {
            wallpaperGrid.activateSelected();
            return;
        }
        root.activateIndex(root.selectedIndex);
    }

    function cycleCategory(delta: int): void {
        const index = categories.indexOf(category);
        const next = ((index + delta) % categories.length + categories.length) % categories.length;
        setCategory(categories[next]);
    }

    function moveSelection(delta: int): void {
        if (results.length === 0)
            return;
        selectedIndex = (selectedIndex + delta + results.length) % results.length;
    }

    function activateIndex(index: int): void {
        if (index < 0 || index >= results.length)
            return;
        const result = results[index];
        if (result.kind === "action") {
            Drawers.close();
            Apps.activate(result);
            return;
        }
        if (Apps.activate(result))
            Drawers.close();
    }

    // ---- Result list -------------------------------------------------------
    ListView {
        id: list

        visible: opacity > 0.001
        opacity: root.wallpaperMode ? 0 : 1
        y: 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        add: Transition {
            Anim {
                property: "opacity"
                from: 0
                to: 1
                type: Anim.DefaultEffects
            }
        }
        remove: Transition {
            Anim {
                property: "opacity"
                from: 1
                to: 0
                type: Anim.DefaultEffects
            }
        }
        move: Transition {
            Anim {
                property: "y"
            }
            Anim {
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
        }
        displaced: Transition {
            Anim {
                property: "y"
            }
            Anim {
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
        }
        width: root.width
        height: root.listHeight
        clip: true
        model: root.results
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: root.overflow

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property bool selected: root.selectedIndex === index

            width: list.width
            height: root.rowHeight

            StyledRect {
                anchors.fill: parent
                radius: Appearance.radii.card
                color: Colors.secondary_container
                opacity: row.selected ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            StyledRect {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                radius: 22
                color: row.selected ? Colors.surface_container_highest : Colors.surface_container_high

                Image {
                    id: appIcon
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    source: row.modelData.iconImage || ""
                    sourceSize.width: 48
                    sourceSize.height: 48
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    visible: status === Image.Ready && source != ""
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !appIcon.visible && !row.modelData.emoji
                    icon: row.modelData.icon || "apps"
                    size: 24
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface
                }

                Text {
                    anchors.centerIn: parent
                    visible: !!row.modelData.emoji
                    text: row.modelData.emoji || ""
                    font.pixelSize: 22
                }
            }

            Item {
                x: 68
                width: row.width - 68 - 100
                height: nameText.implicitHeight + descriptionText.implicitHeight + 2
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: nameText
                    width: parent.width
                    text: row.modelData.name
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    elide: Text.ElideRight

                    Behavior on color {
                        CAnim {}
                    }
                }

                Text {
                    id: descriptionText
                    y: nameText.implicitHeight + 2
                    width: parent.width
                    text: row.modelData.description
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface_variant
                    opacity: row.selected ? 0.8 : 1
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 13
                    elide: Text.ElideRight

                    Behavior on color {
                        CAnim {}
                    }
                }
            }

            StyledRect {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: enterRow.implicitWidth + 20
                implicitHeight: 28
                radius: 14
                color: Colors.surface_container
                opacity: row.selected ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                Row {
                    id: enterRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Enter"
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "keyboard_return"
                        size: 16
                        color: Colors.on_surface_variant
                    }
                }
            }

            StateLayer {
                radius: Appearance.radii.card
                hovered: rowMouse.containsMouse
                pressed: rowMouse.pressed
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.selectedIndex = row.index
                onClicked: root.activateIndex(row.index)
            }
        }
    }

    WallpaperGrid {
        id: wallpaperGrid

        visible: opacity > 0.001
        opacity: root.wallpaperMode ? 1 : 0
        active: root.active && root.wallpaperMode
        y: 0
        width: root.width
        height: root.contentHeight
        query: root.wallpaperQuery
        onActivated: Drawers.close()

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    ScrollBar {
        flickable: list
        x: root.width - 14
        y: list.y
        width: 14
        height: list.height
        visible: root.overflow && !root.wallpaperMode && list.contentHeight > list.height
        wheelStep: root.rowHeight * 3
        z: 20
    }

    Text {
        visible: opacity > 0.001
        opacity: !root.wallpaperMode && root.results.length === 0 ? 1 : 0
        scale: opacity > 0.5 ? 1 : 0.9
        x: 68
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: root.rowHeight / 2
        text: {
            if (search.text.startsWith(Config.launcher.prefixes.calc ?? "="))
                return "Type an expression, e.g. 12 * (3 + 4)";
            return "No results";
        }
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.body

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on scale {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
    }

    // ---- Filter chips ------------------------------------------------------
    Row {
        visible: Config.launcher.showChips
        y: root.contentHeight + root.groupGap
        spacing: 8

        Repeater {
            model: root.categories

            delegate: Chip {
                required property string modelData
                label: modelData
                selected: root.wallpaperMode
                    ? modelData === "Wallpapers"
                    : root.category === modelData
                onClicked: root.setCategory(modelData)
            }
        }
    }

    // ---- Search field ------------------------------------------------------
    StyledRect {
        id: searchField
        y: root.height - height
        width: root.width
        height: root.searchHeight
        radius: height / 2
        color: Colors.surface_container_high

        MouseArea {
            anchors.fill: parent
            onClicked: search.forceActiveFocus()
        }

        MaterialIcon {
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            icon: "search"
            size: 24
            color: Colors.on_surface_variant
        }

        Text {
            x: 56
            anchors.verticalCenter: parent.verticalCenter
            visible: opacity > 0.001
            opacity: search.text.length === 0 ? 1 : 0
            text: root.wallpaperMode
                ? "Search wallpapers…"
                : "Search apps, actions, = calculator, :w wallpapers..."
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 16

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        TextInput {
            id: search
            x: 56
            width: parent.width - 56 - 20
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            selectByMouse: true
            color: Colors.on_surface
            selectionColor: Colors.primary
            selectedTextColor: Colors.on_primary
            font.family: Appearance.fonts.ui
            font.pixelSize: 16

            onTextChanged: root.selectedIndex = 0

            onActiveFocusChanged: {
                if (!activeFocus)
                    Wallpapers.requestPalette("");
            }

            Keys.onUpPressed: event => {
                if (root.wallpaperMode)
                    root.moveGrid(0, -1);
                else
                    root.moveSelection(-1);
                event.accepted = true;
            }
            Keys.onDownPressed: event => {
                if (root.wallpaperMode)
                    root.moveGrid(0, 1);
                else
                    root.moveSelection(1);
                event.accepted = true;
            }
            Keys.onLeftPressed: event => {
                if (root.wallpaperMode) {
                    root.moveGrid(-1, 0);
                    event.accepted = true;
                }
            }
            Keys.onRightPressed: event => {
                if (root.wallpaperMode) {
                    root.moveGrid(1, 0);
                    event.accepted = true;
                }
            }
            Keys.onReturnPressed: event => {
                root.activateCurrent();
                event.accepted = true;
            }
            Keys.onEnterPressed: event => {
                root.activateCurrent();
                event.accepted = true;
            }
            Keys.onEscapePressed: event => {
                Drawers.close();
                event.accepted = true;
            }
            Keys.onTabPressed: event => {
                root.cycleCategory((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
                event.accepted = true;
            }
            Keys.onBacktabPressed: event => {
                root.cycleCategory(-1);
                event.accepted = true;
            }
        }
    }
}
