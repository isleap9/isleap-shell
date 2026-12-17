pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Scrollable launcher result list with selection, enter hint and empty state.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var results: []
    property int selectedIndex: 0
    property int maxVisibleRows: 4
    property real rowHeight: 64
    property bool active: false
    property bool wallpaperMode: false
    property string emptyIcon: "manage_search"
    property string emptyTitle: "No results"
    property string emptySubtitle: "Try searching for something else"
    property string modeKey: ""
    property real _contentOpacity: 1

    signal indexHovered(int index)
    signal activated(int index)

    readonly property int rowsCount: Math.max(1, Math.min(results.length, maxVisibleRows || 1))
    readonly property int listHeight: rowsCount * rowHeight
    readonly property bool overflow: results.length > maxVisibleRows

    visible: opacity > 0.001
    transformOrigin: Item.Center

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    onModeKeyChanged: {
        if (modeKey !== "" && visible)
            modeAnimation.restart();
    }

    SequentialAnimation {
        id: modeAnimation
        NumberAnimation {
            target: root
            property: "_contentOpacity"
            to: 0
            duration: Appearance.anim.fastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultEffectsCurve
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "_contentOpacity"
                to: 1
                duration: Appearance.anim.defaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.defaultEffectsCurve
            }
            NumberAnimation {
                target: root
                property: "scale"
                from: 0.97
                to: 1
                duration: Appearance.anim.defaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.defaultEffectsCurve
            }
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
        opacity: root._contentOpacity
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

    Item {
        id: emptyState
        anchors.fill: parent
        visible: opacity > 0.001
        opacity: (!root.wallpaperMode && root.results.length === 0 ? 1 : 0) * root._contentOpacity
        scale: root._contentOpacity > 0.5 ? 1 : 0.9
        transformOrigin: Item.Center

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

        StyledRect {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            radius: 22
            color: Colors.surface_container_high

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.emptyIcon
                size: 24
                color: Colors.on_surface_variant
            }
        }

        Item {
            x: 68
            width: root.width - 68 - 20
            height: emptyTitleText.implicitHeight + emptySubtitleText.implicitHeight + 2
            anchors.verticalCenter: parent.verticalCenter

            Text {
                id: emptyTitleText
                width: parent.width
                text: root.emptyTitle
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: 16
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                id: emptySubtitleText
                y: emptyTitleText.implicitHeight + 2
                width: parent.width
                text: root.emptySubtitle
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: 13
                elide: Text.ElideRight
            }
        }
    }
}
