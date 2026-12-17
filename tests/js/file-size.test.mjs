import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const files = [
    "quickshell/services/Lyrics.qml",
    "quickshell/services/Weather.qml",
    "quickshell/services/Nmcli.qml",
    "quickshell/services/NmcliSaved.qml",
    "quickshell/services/NmcliEthernet.qml",
    "quickshell/services/Keyboard.qml",
    "quickshell/services/Hypr.qml",
    "quickshell/services/Popouts.qml",
    "quickshell/services/Brightness.qml",
    "quickshell/services/Vpn.qml",
    "quickshell/services/Apps.qml",
    "quickshell/services/LauncherState.qml",
    "quickshell/services/LauncherActions.qml",
    "quickshell/services/Qalculate.qml",
    "quickshell/services/Schemes.qml",
    "quickshell/services/Clipboard.qml",
    "quickshell/services/LauncherSearch.js",
    "quickshell/services/LauncherActions.js",
    "quickshell/services/LauncherEmoji.js",
    "quickshell/services/ClipboardParse.js",
    "quickshell/services/SchemeParse.js",
    "quickshell/services/QalcParse.js",
    "quickshell/services/BeatEstimate.js",
    "quickshell/services/NotifRules.js",
    "quickshell/services/DrawerRules.js",
    "quickshell/services/AssetPaths.js",
    "quickshell/services/BeatTracker.qml",
    "quickshell/services/OsdState.qml",
    "quickshell/services/Notifs.qml",
    "quickshell/modules/drawers/DrawerHost.qml",
    "quickshell/modules/drawers/DrawerEdgeSensors.qml",
    "quickshell/modules/drawers/DrawerOverlays.qml",
    "quickshell/modules/drawers/ControlCenterDrawer.qml",
    "quickshell/modules/drawers/Osd.qml",
    "quickshell/modules/drawers/OsdPanel.qml",
    "quickshell/modules/drawers/PowerMenu.qml",
    "quickshell/modules/drawers/PowerActionCard.qml",
    "quickshell/modules/drawers/NotifBody.qml",
    "quickshell/modules/drawers/ToastCard.qml",
    "quickshell/modules/drawers/ToastContent.qml",
    "quickshell/modules/drawers/ControlCenterNotification.qml",
    "quickshell/modules/drawers/Dashboard.qml",
    "quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml",
    "quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml",
    "quickshell/modules/drawers/dashboard/widgets/MediaDetails.qml",
    "quickshell/modules/frame/bar/GapMarkers.qml",
    "quickshell/modules/frame/bar/SpecialWorkspaces.qml",
    "quickshell/modules/frame/bar/Workspaces.qml",
    "quickshell/modules/frame/bar/workspaces/WorkspaceCell.qml",
    "quickshell/config/ScreenConfig.js",
    "quickshell/config/SparseJsonLayer.qml",
    "quickshell/config/Tokens.js",
    "quickshell/config/Appearance.qml",
    "quickshell/services/NotifEntry.qml",
    "quickshell/services/NotifSources.qml",
    "quickshell/services/SidebarState.qml",
    "quickshell/services/WallpaperPlayback.qml",
    "quickshell/services/Wallpaper.qml",
    "quickshell/services/WallpaperAwww.qml",
    "quickshell/services/WallpaperTransition.js",
    "quickshell/services/WallpaperOwnership.js",
    "quickshell/services/Drawers.qml",
    "quickshell/services/BackgroundLayout.js",
    "quickshell/services/VisualiserMath.js",
    "quickshell/services/RecorderFormat.js",
    "quickshell/services/UtilitiesHelpers.js",
    "quickshell/services/NotifGrouping.js",
    "quickshell/services/NotifStorage.js",
    "quickshell/modules/drawers/UtilitiesDrawer.qml",
    "quickshell/modules/drawers/SidebarDrawer.qml",
    "quickshell/modules/drawers/SidebarUtilitiesSensors.qml",
    "quickshell/modules/drawers/StatusToasts.qml",
    "quickshell/modules/drawers/StatusToastCard.qml",
    "quickshell/modules/drawers/Toasts.qml"
];

function walkQml(dir, out = []) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) walkQml(full, out);
        else if (entry.name.endsWith(".qml")) out.push(full);
    }
    return out;
}

function lineCount(file) {
    const content = fs.readFileSync(file, "utf8");
    return content.endsWith("\n") ? content.slice(0, -1).split("\n").length : content.split("\n").length;
}

test("foundation service files stay within the ~300-line guideline", () => {
    for (const file of files) {
        const lines = lineCount(path.join(root, file));
        assert.ok(lines <= 300, `${file}: ${lines} lines`);
    }
});

test("popout module files stay within the ~300-line guideline", () => {
    const popoutDir = path.join(root, "quickshell/modules/popouts");
    for (const file of walkQml(popoutDir)) {
        const lines = lineCount(file);
        assert.ok(lines <= 300, `${path.relative(root, file)}: ${lines} lines`);
    }
});

test("launcher module files stay within the ~300-line guideline", () => {
    const launcherDir = path.join(root, "quickshell/modules/drawers/launcher");
    const launcherFiles = [
        path.join(root, "quickshell/modules/drawers/Launcher.qml"),
        ...walkQml(launcherDir)
    ];
    for (const file of launcherFiles) {
        const lines = lineCount(file);
        assert.ok(lines <= 300, `${path.relative(root, file)}: ${lines} lines`);
    }
});

test("sidebar, utilities and background QML stays within the ~300-line guideline", () => {
    for (const dir of ["quickshell/modules/background", "quickshell/modules/drawers/sidebar", "quickshell/modules/drawers/utilities"]) {
        for (const file of walkQml(path.join(root, dir))) {
            const lines = lineCount(file);
            assert.ok(lines <= 300, `${path.relative(root, file)}: ${lines} lines`);
        }
    }
});
