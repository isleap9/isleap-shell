pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs.components
import qs.config
import qs.services
import "../../services/PopoutHelpers.js" as Helpers
import "bar"

// Bar rendered inside the frame along Config.bar.edge. Modules come from
// Config.bar.modules in order, minus anything listed in Config.bar.disabled.
Item {
    id: root

    anchors.fill: parent

    required property ShellScreen screen
    required property string edge
    required property int thickness

    property bool launcherOpen: false
    property bool revealBar: false
    property bool dragArmed: false
    property point statusAnchor: Qt.point(width / 2, height / 2)

    signal launcherRequested
    signal powerRequested
    signal launcherHovered(bool hovered)

    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property bool popoutOpenHere: Popouts.hasCurrent && Popouts.screenName === root.screen.name
    readonly property bool autoHidden: Config.bar.autoHide && !root.revealBar && !root.popoutOpenHere

    readonly property int trayItemCount: {
        const raw = SystemTray.items ? SystemTray.items.values : [];
        const entries = raw.map(item => ({ id: item.id, passive: item.status === Status.Passive }));
        return Helpers.filterTrayEntries(entries, Config.bar.tray.hiddenIcons ?? []).length;
    }

    readonly property var enabledModules: {
        const known = ["logo", "launcher", "workspaces", "activeWindow", "spacer", "tray", "resources", "status", "clock", "power"];
        const disabled = Config.bar.disabled ?? [];
        const configured = Config.bar.modules ?? [];
        const list = configured.filter(name => known.includes(name) && !disabled.includes(name));

        // Older config files predate the tray module: keep it visible by
        // default next to the status capsule unless it is explicitly disabled.
        if (!configured.includes("tray") && !disabled.includes("tray")) {
            const statusIndex = list.indexOf("status");
            if (statusIndex === -1)
                list.push("tray");
            else
                list.splice(statusIndex, 0, "tray");
        }

        // Optional compact resource rings are controlled by the dashboard
        // settings (off by default) and sit before the status capsule.
        if (Config.dashboard.resources.barModule && !disabled.includes("resources") && !list.includes("resources")) {
            const statusIndex = list.indexOf("status");
            if (statusIndex === -1)
                list.push("resources");
            else
                list.splice(statusIndex, 0, "resources");
        }
        return list.filter(name => name !== "tray" || root.trayItemCount > 0);
    }

    readonly property real stripX: edge === "right" ? width - thickness : 0
    readonly property real stripY: edge === "bottom" ? height - thickness : 0
    readonly property real stripWidth: vertical ? thickness : width
    readonly property real stripHeight: vertical ? height : thickness

    Item {
        id: strip
        x: root.stripX
        y: root.stripY
        width: root.stripWidth
        height: root.stripHeight

        // Subtle handle shown when auto-hide is active.
        Rectangle {
            visible: root.autoHidden
            anchors.centerIn: parent
            width: root.vertical ? 4 : 36
            height: root.vertical ? 36 : 4
            radius: 2
            color: Colors.outline_variant
            opacity: 0.8
        }

        Item {
            id: stripContent
            anchors.fill: parent
            enabled: !root.autoHidden
            opacity: root.autoHidden ? 0 : 1

            transform: Translate {
                x: root.autoHidden ? (root.edge === "left" ? -root.thickness / 2 : root.edge === "right" ? root.thickness / 2 : 0) : 0
                y: root.autoHidden ? (root.edge === "top" ? -root.thickness / 2 : root.edge === "bottom" ? root.thickness / 2 : 0) : 0

                Behavior on x {
                    Anim {
                        type: Anim.root.autoHidden ? Anim.Emphasized : Anim.DefaultSpatial
                    }
                }
                Behavior on y {
                    Anim {
                        type: Anim.root.autoHidden ? Anim.Emphasized : Anim.DefaultSpatial
                    }
                }
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            GridLayout {
                anchors.fill: parent
                anchors.margins: 6
                columns: root.vertical ? 1 : Math.max(1, moduleRepeater.count)
                rows: root.vertical ? Math.max(1, moduleRepeater.count) : 1
                columnSpacing: 8
                rowSpacing: 8

                Repeater {
                    id: moduleRepeater
                    model: root.enabledModules

                    delegate: Item {
                        id: moduleHolder

                        required property string modelData
                        readonly property bool isSpacer: modelData === "spacer"

                        implicitWidth: moduleLoader.item ? moduleLoader.item.implicitWidth : 0
                        implicitHeight: moduleLoader.item ? moduleLoader.item.implicitHeight : 0

                        function syncStatusAnchor(): void {
                            if (moduleHolder.modelData !== "status" || !moduleLoader.item)
                                return;
                            const point = moduleLoader.mapToItem(root, moduleLoader.width / 2, moduleLoader.height / 2);
                            root.statusAnchor = Qt.point(point.x, point.y);
                            if (root.screen)
                                Popouts.setBarAnchor(root.screen.name, point.x, point.y);
                        }

                        onXChanged: syncStatusAnchor()
                        onYChanged: syncStatusAnchor()
                        onWidthChanged: syncStatusAnchor()
                        onHeightChanged: syncStatusAnchor()
                        Component.onCompleted: Qt.callLater(syncStatusAnchor)
                        Component.onDestruction: {
                            if (moduleHolder.modelData === "status")
                                root.statusAnchor = Qt.point(root.width / 2, root.height / 2);
                        }

                        Layout.fillWidth: !root.vertical && isSpacer
                        Layout.fillHeight: root.vertical && isSpacer
                        Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter

                        Loader {
                            id: moduleLoader
                            anchors.fill: parent
                            onItemChanged: moduleHolder.syncStatusAnchor()
                            sourceComponent: {
                                switch (moduleHolder.modelData) {
                                case "logo":
                                    return logoComp;
                                case "launcher":
                                    return launcherComp;
                                case "workspaces":
                                    return workspacesComp;
                                case "activeWindow":
                                    return activeWindowComp;
                                case "spacer":
                                    return spacerComp;
                                case "tray":
                                    return trayComp;
                                case "resources":
                                    return resourcesComp;
                                case "status":
                                    return statusComp;
                                case "clock":
                                    return clockComp;
                                case "power":
                                    return powerComp;
                                default:
                                    return null;
                                }
                            }
                        }
                    }
                }
            }
        }

        // Drag-away gesture reveals the auto-hidden bar when show-on-hover is
        // off. Coordinates are local to the strip, so dragging past the bar's
        // outer edge yields negative (or beyond-size) values.
        MouseArea {
            id: dragRevealArea
            anchors.fill: parent
            enabled: Config.bar.autoHide && !Config.bar.showOnHover && root.autoHidden
            preventStealing: true
            property point pressPos: Qt.point(0, 0)

            onPressed: event => pressPos = Qt.point(event.x, event.y)
            onPositionChanged: event => {
                if (!pressed)
                    return;
                const threshold = Math.max(0, Config.bar.dragThreshold);
                let away = false;
                if (root.edge === "left")
                    away = event.x - pressPos.x > threshold;
                else if (root.edge === "right")
                    away = pressPos.x - event.x > threshold;
                else if (root.edge === "top")
                    away = event.y - pressPos.y > threshold;
                else
                    away = pressPos.y - event.y > threshold;
                if (away) {
                    root.dragArmed = false;
                    root.revealBar = true;
                }
            }
        }

        // Hover detector over the whole bar strip. HoverHandler does not grab
        // presses, so modules underneath keep receiving clicks and wheel events.
        HoverHandler {
            id: stripHover
            onHoveredChanged: {
                if (!Config.bar.autoHide) {
                    root.revealBar = false;
                    root.dragArmed = false;
                    return;
                }
                if (Config.bar.showOnHover) {
                    root.revealBar = hovered;
                    root.dragArmed = false;
                    return;
                }
                if (hovered) {
                    root.dragArmed = true;
                } else if (root.dragArmed) {
                    root.revealBar = false;
                    root.dragArmed = false;
                }
            }
        }

        // Scroll actions on the strip: first half adjusts volume, second half
        // adjusts brightness (when enabled in Config.bar.scrollActions).
        WheelHandler {
            id: barScroll
            enabled: Config.bar.scrollActions.volume || Config.bar.scrollActions.brightness
            onWheel: event => {
                const delta = event.angleDelta.y;
                if (delta === 0)
                    return;
                const along = root.vertical ? event.y : event.x;
                const extent = root.vertical ? root.stripHeight : root.stripWidth;
                const firstHalf = along < extent / 2;
                if (firstHalf && Config.bar.scrollActions.volume) {
                    if (delta > 0)
                        Audio.increment(0.05);
                    else
                        Audio.decrement(0.05);
                    event.accepted = true;
                } else if (!firstHalf && Config.bar.scrollActions.brightness) {
                    if (delta > 0)
                        Brightness.increment(5);
                    else
                        Brightness.decrement(5);
                    event.accepted = true;
                }
            }
        }
    }

    Component {
        id: logoComp
        OsIcon {
            onClicked: root.launcherRequested()
        }
    }

    Component {
        id: launcherComp
        LauncherButton {
            active: root.launcherOpen
            onClicked: root.launcherRequested()
            onHoveredChanged: hovered => root.launcherHovered(hovered)
        }
    }

    Component {
        id: workspacesComp
        Workspaces {
            screen: root.screen
            vertical: root.vertical
        }
    }

    Component {
        id: activeWindowComp
        ActiveWindow {
            vertical: root.vertical
            anchorRoot: root
            onPopoutHovered: (name, x, y, entered) => {
                if (entered)
                    Popouts.hoverEnter(name, root.screen.name, x, y);
                else
                    Popouts.hoverLeave();
            }
            onPopoutRequested: (name, x, y) => Popouts.togglePinned(name, root.screen.name, x, y)
        }
    }

    Component {
        id: spacerComp
        Item {}
    }

    Component {
        id: trayComp
        Tray {
            screen: root.screen
            vertical: root.vertical
            edge: root.edge
            anchorRoot: root
            onTrayPopoutHovered: (item, x, y, entered) => {
                if (entered)
                    Popouts.hoverTrayEnter(root.screen.name, x, y, item);
                else
                    Popouts.hoverLeave();
            }
            onTrayPopoutRequested: (item, x, y) => Popouts.togglePinnedTray(root.screen.name, x, y, item)
        }
    }

    Component {
        id: resourcesComp
        Resources {
            vertical: root.vertical
        }
    }

    Component {
        id: statusComp
        StatusCapsule {
            vertical: root.vertical
            anchorRoot: root
            onPopoutHovered: (name, x, y, entered) => {
                if (entered)
                    Popouts.hoverEnter(name, root.screen.name, x, y);
                else
                    Popouts.hoverLeave();
            }
            onPopoutRequested: (name, x, y) => Popouts.togglePinned(name, root.screen.name, x, y)
        }
    }

    Component {
        id: clockComp
        BarClock {
            vertical: root.vertical
            onClicked: Drawers.toggle("dashboard")
        }
    }

    Component {
        id: powerComp
        PowerButton {
            onClicked: root.powerRequested()
        }
    }
}
