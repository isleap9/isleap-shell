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

    readonly property var sections: ["audio", "network", "bluetooth", "battery"]
    readonly property var names: ["launcher", "dashboard", "controlcenter", "power"].concat(root.sections)

    property string current: ""
    property string targetScreen: ""
    property string lastSection: "audio"
    property string dashboardTab: "dashboard"

    readonly property var dashboardTabs: ["dashboard", "media", "performance", "weather"]

    readonly property bool anyOpen: current !== ""
    readonly property bool launcherOpen: current === "launcher"
    readonly property bool dashboardOpen: current === "dashboard"
    readonly property bool powerOpen: current === "power"
    readonly property bool sectionOpen: root.sections.indexOf(current) !== -1
    readonly property string section: sectionOpen ? current : lastSection

    property real launcherProgress: current === "launcher" ? 1 : 0
    property real dashboardProgress: current === "dashboard" ? 1 : 0
    property real controlCenterProgress: current === "controlcenter" ? 1 : 0
    property real powerProgress: current === "power" ? 1 : 0
    property real sectionProgress: sectionOpen ? 1 : 0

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
    Behavior on sectionProgress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }

    function isValid(name: string): bool {
        return root.names.indexOf(name) !== -1;
    }

    function isSection(name: string): bool {
        return root.sections.indexOf(name) !== -1;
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
        if (root.isSection(name))
            root.lastSection = name;
        root.targetScreen = (screenName && screenName.length > 0)
            ? screenName
            : root.focusedScreenName();
        root.current = name;
    }

    function close(): void {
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
