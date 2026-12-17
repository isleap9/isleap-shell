pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config

// Shared drawer state + animated progress values. Only one drawer is open at
// a time; DrawerHost and Frame read the same progress values so the cutout,
// flares and input mask stay in sync during the default spatial animation.
Singleton {
    id: root

    readonly property var names: ["launcher", "dashboard", "controlcenter", "power", "sidebar", "utilities"]
    readonly property real sidebarWidth: 430
    readonly property real utilitiesWidth: 430

    property string current: ""
    property string targetScreen: ""
    property string dashboardTab: "dashboard"
    property bool dashboardHoverActive: false

    readonly property var dashboardTabs: ["dashboard", "media", "performance", "weather"]

    readonly property bool anyOpen: current !== ""
    readonly property bool launcherOpen: current === "launcher"
    readonly property bool dashboardOpen: current === "dashboard"
    readonly property bool powerOpen: current === "power"
    readonly property bool sidebarOpen: current === "sidebar"
    readonly property bool utilitiesOpen: current === "utilities"

    readonly property string activeTargetScreen: root.current !== "" && root.targetScreen !== "" ? root.targetScreen : root.focusedScreenName()
    readonly property bool launcherEnabledHere: Config.forScreen(root.activeTargetScreen).launcher.enabled
    readonly property bool dashboardEnabledHere: Config.forScreen(root.activeTargetScreen).dashboard.enabled
    readonly property bool powerEnabledHere: Config.forScreen(root.activeTargetScreen).session.enabled
    readonly property bool sidebarEnabledHere: Config.forScreen(root.activeTargetScreen).sidebar.enabled
    readonly property bool utilitiesEnabledHere: Config.forScreen(root.activeTargetScreen).utilities.enabled
    onLauncherEnabledHereChanged: { if (!root.launcherEnabledHere && root.current === "launcher") root.close(); }
    onDashboardEnabledHereChanged: { if (!root.dashboardEnabledHere && root.current === "dashboard") root.close(); }
    onPowerEnabledHereChanged: { if (!root.powerEnabledHere && root.current === "power") root.close(); }
    onSidebarEnabledHereChanged: { if (!root.sidebarEnabledHere && root.current === "sidebar") root.close(); }
    onUtilitiesEnabledHereChanged: { if (!root.utilitiesEnabledHere && root.current === "utilities") root.close(); }

    property real launcherProgress: current === "launcher" ? 1 : 0
    property real dashboardProgress: current === "dashboard" ? 1 : 0
    property real controlCenterProgress: current === "controlcenter" ? 1 : 0
    property real powerProgress: current === "power" ? 1 : 0
    property real sidebarProgress: current === "sidebar" ? 1 : 0
    property real utilitiesProgress: current === "utilities" ? 1 : 0

    Behavior on launcherProgress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }
    Behavior on dashboardProgress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }
    Behavior on controlCenterProgress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }
    Behavior on powerProgress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }
    Behavior on sidebarProgress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }
    Behavior on utilitiesProgress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }
    function isValid(name: string): bool {
        return root.names.indexOf(name) !== -1;
    }

    function focusedScreenName(): string {
        if (Config.monitors.popups === "main") {
            const screens = Quickshell.screens;
            const chosen = screens.find(screen => screen.name === Config.monitors.main);
            if (chosen)
                return chosen.name;
            const biggest = [...screens].sort((a, b) => b.width * b.height - a.width * a.height)[0];
            if (biggest)
                return biggest.name;
        }
        const monitor = Hyprland.focusedMonitor;
        if (monitor?.name)
            return monitor.name;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    function enabledOn(name: string, screenName: string): bool {
        const target = screenName && screenName.length > 0 ? screenName : root.focusedScreenName();
        const cfg = Config.forScreen(target);
        if (name === "launcher") return !!cfg.launcher.enabled;
        if (name === "dashboard") return !!cfg.dashboard.enabled;
        if (name === "power") return !!cfg.session.enabled;
        if (name === "sidebar") return !!cfg.sidebar.enabled;
        if (name === "utilities") return !!cfg.utilities.enabled;
        return true;
    }

    function toggle(name: string): void {
        if (!isValid(name))
            return;
        const target = root.focusedScreenName();
        if (!root.enabledOn(name, target))
            return;
        if (root.current === name)
            root.close();
        else
            root.openOn(name, target);
    }

    function open(name: string): void {
        root.openOn(name, "");
    }

    function openOn(name: string, screenName: string): void {
        if (!isValid(name))
            return;
        const target = (screenName && screenName.length > 0) ? screenName : root.focusedScreenName();
        if (!root.enabledOn(name, target))
            return;
        root.targetScreen = target;
        root.dashboardHoverActive = false;
        root.current = name;
    }

    function openHover(name: string, screenName: string): void {
        if (!isValid(name))
            return;
        const target = (screenName && screenName.length > 0) ? screenName : root.focusedScreenName();
        if (!root.enabledOn(name, target))
            return;
        root.targetScreen = target;
        root.dashboardHoverActive = name === "dashboard";
        root.current = name;
    }

    function close(): void {
        root.dashboardHoverActive = false;
        root.current = "";
    }

    function isOpen(name: string): bool {
        return root.current === name;
    }

    function setDashboardTab(id: string): void {
        if (root.dashboardTabs.indexOf(id) === -1)
            return;
        root.dashboardTab = id;
    }

    IpcHandler {
        target: "drawers"

        function toggle(name: string): void {
            root.toggle(name);
        }

        function open(name: string): void {
            root.open(name);
        }

        function close(): void {
            root.close();
        }

        function list(): string {
            return root.names.join(",");
        }

        function isOpen(name: string): bool {
            return root.isOpen(name);
        }
    }

    IpcHandler {
        target: "dashboard"

        function tab(id: string): void {
            root.setDashboardTab(id);
        }

        function current(): string {
            return root.dashboardTab;
        }
    }
}
