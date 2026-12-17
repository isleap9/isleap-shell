pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Scrollable launcher result list with selection, enter hint and empty state.
Item {
    id: root

    property var results: []
    property int selectedIndex: 0
    property int maxVisibleRows: 4
    property real rowHeight: 64
    property bool active: false
    property bool wallpaperMode: false
    property string emptyText: "No results"

    signal indexHovered(int index)
    signal activated(int index)

    readonly property int rowsCount: Math.max(1, Math.min(results.length, maxVisibleRows || 1))
    readonly property int listHeight: rowsCount * rowHeight
    readonly property bool overflow: results.length > maxVisibleRows

    visible: opacity > 0.001

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    function ensureSelected(): void {
        if (list.count > 0)
            list.positionViewAtIndex(Math.min(root.selectedIndex, list.count - 1), ListView.Contain);
    }

    function copyCalc(data): void {
        if (!data)
            return;
        const raw = String(data.rawResult || data.copyText || "");
        if (raw === "")
            return;
        Quickshell.clipboardText = raw;
        Drawers.close();
    }

    onResultsChanged: Qt.callLater(() => root.ensureSelected())
    onSelectedIndexChanged: root.ensureSelected()

    ListView {
        id: list

        y: 0
        width: root.width
        height: root.listHeight
        clip: true
        model: root.results
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: root.overflow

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

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property bool selected: root.selectedIndex === index

            width: list.width
            height: root.rowHeight

            LauncherResultRow {
                anchors.fill: parent
                visible: row.modelData.kind !== "calc"
                    && row.modelData.kind !== "scheme"
                    && row.modelData.kind !== "variant"
                    && row.modelData.kind !== "clipboard"
                modelData: row.modelData
                selected: row.selected
                onHovered: root.indexHovered(row.index)
                onActivated: root.activated(row.index)
            }

            LauncherCalcRow {
                anchors.fill: parent
                visible: row.modelData.kind === "calc"
                rowData: row.modelData
                selected: row.selected
                openLabel: "Open in calculator"
                onHovered: root.indexHovered(row.index)
                onCopyRequested: root.copyCalc(row.modelData)
            }

            LauncherSchemeRow {
                anchors.fill: parent
                visible: row.modelData.kind === "scheme" || row.modelData.kind === "variant"
                rowData: row.modelData
                selected: row.selected
                check: !!row.modelData.current
                onHovered: root.indexHovered(row.index)
                onActivated: root.activated(row.index)
            }

            LauncherClipboardRow {
                anchors.fill: parent
                visible: row.modelData.kind === "clipboard"
                rowData: row.modelData
                selected: row.selected
                onHovered: root.indexHovered(row.index)
                onActivated: root.activated(row.index)
                onRemoveRequested: Clipboard.remove(row.modelData.payload)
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
        text: root.emptyText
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
}
