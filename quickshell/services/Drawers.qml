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

    readonly property var names: ["launcher", "dashboard", "controlcenter", "power"]

    property string current: ""
    property string targetScreen: ""
    property string dashboardTab: "dashboard"
    property bool dashboardHoverActive: false

    readonly property var dashboardTabs: ["dashboard", "media", "performance", "weather"]

    readonly property bool anyOpen: current !== ""
    readonly property bool launcherOpen: current === "launcher"
    readonly property bool dashboardOpen: current === "dashboard"
    readonly property bool powerOpen: current === "power"

    property real launcherProgress: current === "launcher" ? 1 : 0
    property real dashboardProgress: current === "dashboard" ? 1 : 0
    property real controlCenterProgress: current === "controlcenter" ? 1 : 0
    property real powerProgress: current === "power" ? 1 : 0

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

    function toggle(name: string): void {
        if (!isValid(name))
            return;
        if (name === "launcher" && !Config.launcher.enabled)
            return;
        if (name === "dashboard" && !Config.dashboard.enabled)
            return;
        if (name === "power" && !Config.session.enabled)
            return;
        if (root.current === name)
            root.close();
        else
            root.open(name);
    }

    function open(name: string): void {
        root.openOn(name, "");
    }

    function openOn(name: string, screenName: string): void {
        if (!isValid(name))
            return;
        if (name === "launcher" && !Config.launcher.enabled)
            return;
        if (name === "dashboard" && !Config.dashboard.enabled)
            return;
        if (name === "power" && !Config.session.enabled)
            return;
        root.targetScreen = (screenName && screenName.length > 0)
            ? screenName
            : root.focusedScreenName();
        root.dashboardHoverActive = false;
        root.current = name;
    }

    function openHover(name: string, screenName: string): void {
        if (!isValid(name))
            return;
        if (name === "launcher" && !Config.launcher.enabled)
            return;
        if (name === "dashboard" && !Config.dashboard.enabled)
            return;
        if (name === "power" && !Config.session.enabled)
            return;
        root.targetScreen = (screenName && screenName.length > 0)
            ? screenName
            : root.focusedScreenName();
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

    Connections {
        target: Config.launcher
        function onEnabledChanged(): void {
            if (!Config.launcher.enabled && root.current === "launcher")
                root.close();
        }
    }

    Connections {
        target: Config.dashboard
        function onEnabledChanged(): void {
            if (!Config.dashboard.enabled && root.current === "dashboard")
                root.close();
        }
    }

    Connections {
        target: Config.session
        function onEnabledChanged(): void {
            if (!Config.session.enabled && root.current === "power")
                root.close();
        }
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
