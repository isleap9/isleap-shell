import QtQuick
import qs.config
import qs.services

// Frame-edge hover/drag sensors for the bottom-right utilities drawer and the
// right-edge notification sidebar. Hover-opened panels auto-close after the
// pointer leaves their sensor and content; explicit opens stay pinned until
// Esc/outside-click/another drawer.
Item {
    id: root

    readonly property var screenCfg: Config.forScreen(root.screenName)
    property string screenName: ""
    property real cutoutX: 0
    property real cutoutY: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property real cutoutWidth: 0
    property real cutoutHeight: 0
    property real edgeBottom: 0
    property real edgeRight: 0
    property bool utilitiesContentHovered: false
    property bool sidebarContentHovered: false

    property bool utilitiesHoverOpened: false
    property bool sidebarHoverOpened: false

    anchors.fill: parent

    function isTargetScreen(): bool {
        return Drawers.targetScreen === "" || Drawers.targetScreen === root.screenName;
    }

    readonly property bool utilitiesSensorEnabled: screenCfg.utilities.enabled
        && screenCfg.utilities.showOnHover && screenCfg.bar.edge !== "bottom"
    readonly property real utilitiesCornerWidth: Math.min(Drawers.utilitiesWidth, Math.max(0, root.cutoutWidth))

    readonly property bool sidebarHoverEnabled: screenCfg.sidebar.enabled
        && screenCfg.sidebar.showOnHover && screenCfg.bar.edge !== "right"
    readonly property bool sidebarDragEnabled: screenCfg.sidebar.enabled
        && !screenCfg.sidebar.showOnHover && screenCfg.bar.edge !== "right"
    readonly property real sidebarEdgeRight: root.cutoutRight
        + ((Drawers.targetScreen === "" || Drawers.targetScreen === root.screenName)
            ? Drawers.sidebarWidth * Drawers.sidebarProgress : 0)
    readonly property real sidebarSensorHeight: screenCfg.sidebar.showOnHover
        ? Math.min(root.cutoutHeight, Math.max(screenCfg.sidebar.minHoverThreshold ?? 200, 200))
        : root.cutoutHeight

    function updateUtilitiesClose(): void {
        if (root.utilitiesHoverOpened && Drawers.current === "utilities" && root.isTargetScreen()
            && !utilitiesHover.hovered && !root.utilitiesContentHovered)
            utilitiesCloseTimer.restart();
        else
            utilitiesCloseTimer.stop();
    }

    function updateSidebarClose(): void {
        if (root.sidebarHoverOpened && Drawers.current === "sidebar" && root.isTargetScreen()
            && !sidebarHover.hovered && !root.sidebarContentHovered)
            sidebarCloseTimer.restart();
        else
            sidebarCloseTimer.stop();
    }

    onUtilitiesContentHoveredChanged: root.updateUtilitiesClose()
    onSidebarContentHoveredChanged: root.updateSidebarClose()

    Connections {
        target: Drawers
        function onCurrentChanged(): void {
            if (Drawers.current !== "utilities") {
                root.utilitiesHoverOpened = false;
                utilitiesHoverTimer.stop();
                utilitiesCloseTimer.stop();
            }
            if (Drawers.current !== "sidebar") {
                root.sidebarHoverOpened = false;
                sidebarHoverTimer.stop();
                sidebarCloseTimer.stop();
            }
            root.updateUtilitiesClose();
            root.updateSidebarClose();
        }
    }

    // ---- Utilities: bottom-right frame corner hover -----------------------
    Item {
        id: utilitiesHoverSensor

        visible: enabled
        enabled: root.utilitiesSensorEnabled
        x: root.cutoutRight - root.utilitiesCornerWidth
        y: root.cutoutBottom
        width: root.utilitiesCornerWidth
        height: Math.max(1, root.edgeBottom)

        HoverHandler {
            id: utilitiesHover
            onHoveredChanged: {
                if (hovered) {
                    if (Drawers.current === "")
                        utilitiesHoverTimer.restart();
                } else {
                    utilitiesHoverTimer.stop();
                }
                root.updateUtilitiesClose();
            }
        }
    }

    Timer {
        id: utilitiesHoverTimer
        interval: Math.max(0, root.screenCfg.drawers.hoverDelayMs)
        repeat: false
        onTriggered: {
            if (root.utilitiesSensorEnabled && Drawers.current === "") {
                root.utilitiesHoverOpened = true;
                Drawers.openOn("utilities", root.screenName);
            }
        }
    }

    Timer {
        id: utilitiesCloseTimer
        interval: 200
        repeat: false
        onTriggered: {
            if (root.utilitiesHoverOpened && Drawers.current === "utilities"
                && root.isTargetScreen() && !utilitiesHover.hovered && !root.utilitiesContentHovered)
                Drawers.close();
        }
    }

    // ---- Sidebar: right frame edge hover or drag --------------------------
    Item {
        id: sidebarSensor

        visible: enabled
        enabled: root.sidebarHoverEnabled || root.sidebarDragEnabled
        x: root.sidebarEdgeRight
        y: root.cutoutY
        width: Math.max(1, root.edgeRight)
        height: Math.max(1, root.sidebarSensorHeight)

        HoverHandler {
            id: sidebarHover
            enabled: root.sidebarHoverEnabled
            onHoveredChanged: {
                if (hovered) {
                    if (Drawers.current === "")
                        sidebarHoverTimer.restart();
                } else {
                    sidebarHoverTimer.stop();
                }
                root.updateSidebarClose();
            }
        }

        MouseArea {
            id: sidebarDrag
            anchors.fill: parent
            enabled: root.sidebarDragEnabled
            acceptedButtons: Qt.LeftButton
            preventStealing: true
            property real pressX: 0

            onPressed: mouse => {
                pressX = mouse.x;
            }
            onPositionChanged: mouse => {
                if (!pressed)
                    return;
                const threshold = Math.max(1, root.screenCfg.sidebar.dragThreshold || 80);
                const delta = pressX - mouse.x;
                if (delta >= threshold && Drawers.current === "")
                    Drawers.openOn("sidebar", root.screenName);
                else if (-delta >= threshold && Drawers.current === "sidebar" && root.isTargetScreen())
                    Drawers.close();
            }
        }
    }

    Timer {
        id: sidebarHoverTimer
        interval: Math.max(0, root.screenCfg.drawers.hoverDelayMs)
        repeat: false
        onTriggered: {
            if (root.sidebarHoverEnabled && Drawers.current === "") {
                root.sidebarHoverOpened = true;
                Drawers.openOn("sidebar", root.screenName);
            }
        }
    }

    Timer {
        id: sidebarCloseTimer
        interval: 200
        repeat: false
        onTriggered: {
            if (root.sidebarHoverOpened && Drawers.current === "sidebar"
                && root.isTargetScreen() && !sidebarHover.hovered && !root.sidebarContentHovered)
                Drawers.close();
        }
    }
}
