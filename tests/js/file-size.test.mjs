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

test("settings pages, editors, scope UI and helpers stay within the ~300-line guideline", () => {
    const settingsDir = path.join(root, "quickshell/modules/settings");
    // Pre-existing oversized settings files left untouched by the parity slice:
    // pages/MonitorsPage.qml, pages/WallpaperPage.qml, SettingsNav.qml,
    // MonitorDiagram.qml, SchemeCard.qml and SettingsDefaults.js. They are
    // intentionally excluded from this cap list rather than raising the cap.
    const preExistingOversized = new Set([
        "quickshell/modules/settings/pages/MonitorsPage.qml",
        "quickshell/modules/settings/pages/WallpaperPage.qml",
        "quickshell/modules/settings/SettingsNav.qml",
        "quickshell/modules/settings/MonitorDiagram.qml",
        "quickshell/modules/settings/SchemeCard.qml",
        "quickshell/modules/settings/SettingsDefaults.js"
    ].map(rel => path.join(root, rel)));

    for (const rel of [
        "pages/bar", "pages/dashboard", "pages/launcher", "pages/utilities", "pages/services",
        "pages/notifications", "pages/tokens", "pages/background", "editors"
    ]) {
        const dir = path.join(settingsDir, rel);
        assert.ok(fs.existsSync(dir), `missing settings directory ${rel}`);
        assert.ok(fs.readdirSync(dir).some(name => name.endsWith(".qml")), `empty settings directory ${rel}`);
    }

    const explicitFiles = [
        "quickshell/services/SettingsScope.qml",
        "quickshell/components/SettingRow.qml",
        "quickshell/modules/settings/SettingsEditors.js",
        "quickshell/modules/settings/SettingsPages.js",
        "quickshell/modules/settings/SettingsSearch.js",
        "quickshell/modules/settings/SettingsPageLoader.qml",
        "quickshell/modules/settings/SettingsContent.qml",
        "quickshell/modules/settings/SettingsHeader.qml",
        "quickshell/modules/settings/SettingsWindow.qml",
        "quickshell/modules/settings/ScopeSelector.qml",
        "quickshell/modules/settings/ScopeErrorBanner.qml",
        "quickshell/modules/settings/ScopeOverrideBadge.qml",
        "quickshell/modules/settings/SettingDropdown.qml",
        "quickshell/modules/settings/SettingStepper.qml",
        "quickshell/modules/settings/SettingTextField.qml",
        "quickshell/modules/settings/SettingTextBox.qml",
        "quickshell/modules/settings/SettingsSlider.qml",
        "quickshell/modules/settings/SettingsSearchResults.qml",
        "quickshell/modules/settings/BarEdgePreview.qml",
        "quickshell/modules/settings/CurvePreview.qml",
        "quickshell/modules/settings/PalettePreview.qml",
        "quickshell/modules/settings/pages/BackgroundPage.qml",
        "quickshell/modules/settings/pages/TokensPage.qml",
        "quickshell/modules/settings/pages/SidebarPage.qml",
        "quickshell/modules/settings/pages/UtilitiesPage.qml",
        "quickshell/modules/settings/pages/OsdPage.qml",
        "quickshell/modules/settings/pages/SessionPage.qml",
        "quickshell/modules/settings/pages/AppsPage.qml",
        "quickshell/modules/settings/pages/PowerPage.qml",
        "quickshell/modules/settings/pages/LanguageRegionPage.qml",
        "quickshell/modules/settings/pages/AboutPage.qml",
        "quickshell/modules/settings/pages/LauncherPage.qml",
        "quickshell/modules/settings/pages/DashboardPage.qml",
        "quickshell/modules/settings/pages/ServicesPage.qml",
        "quickshell/modules/settings/pages/DrawersPage.qml",
        "quickshell/modules/settings/pages/AnimationsPage.qml",
        "quickshell/modules/settings/pages/AppearancePage.qml",
        "quickshell/modules/settings/pages/BarPage.qml"
    ];
    for (const rel of explicitFiles) {
        const full = path.join(root, rel);
        assert.ok(fs.existsSync(full), `missing settings file ${rel}`);
        const lines = lineCount(full);
        assert.ok(lines <= 300, `${rel}: ${lines} lines`);
    }

    function walkSettings(dir, out = []) {
        for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
            const full = path.join(dir, entry.name);
            if (entry.isDirectory()) walkSettings(full, out);
            else if (entry.name.endsWith(".qml") || entry.name.endsWith(".js")) out.push(full);
        }
        return out;
    }

    let checked = 0;
    for (const file of walkSettings(settingsDir)) {
        if (preExistingOversized.has(file))
            continue;
        checked++;
        const lines = lineCount(file);
        assert.ok(lines <= 300, `${path.relative(root, file)}: ${lines} lines`);
    }
    assert.ok(checked >= 60, `expected to cap the full settings tree, only saw ${checked} files`);
});
