import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

function walk(dir, out = []) {
    const full = path.join(root, dir);
    if (!fs.existsSync(full))
        return out;
    for (const entry of fs.readdirSync(full, { withFileTypes: true })) {
        const rel = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(rel, out);
        else if (entry.name.endsWith(".qml")) out.push(rel);
    }
    return out;
}

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function codeOnly(src) {
    return src.split("\n").map(line => {
        const i = line.indexOf("//");
        return i >= 0 ? line.slice(0, i) : line;
    }).join("\n");
}

function assertNoDirectTokens(dir) {
    for (const file of walk(dir)) {
        assert.doesNotMatch(codeOnly(read(file)), /Appearance\.(?:fonts|radii|spacing)\./, `${file} uses global tokens`);
    }
}

test("shared components use screen-resolved per-monitor tokens", () => {
    for (const file of walk("quickshell/components")) {
        const src = read(file);
        if (/screenTokens\.(?:fonts|radii|spacing)\./.test(src))
            assert.match(src, /property\s+var\s+screenTokens\s*:/, `${file} missing screenTokens property`);
    }
    assertNoDirectTokens("quickshell/components");
});

function assertNoDirectConfig(dir) {
    for (const file of walk(dir)) {
        const src = codeOnly(read(file));
        assert.doesNotMatch(src, /\bConfig\b(?!\s*\.\s*forScreen\b)/, `${file} reads global Config directly`);
    }
}

test("frame and bar resolve per-screen config and tokens", () => {
    assertNoDirectTokens("quickshell/modules/frame");
    assertNoDirectConfig("quickshell/modules/frame");
    for (const rel of ["quickshell/modules/frame/Frame.qml", "quickshell/modules/frame/Reserve.qml",
        "quickshell/modules/frame/Bar.qml", "quickshell/modules/frame/bar/Workspaces.qml"])
        assert.ok(read(rel).includes("Config.forScreen"), rel);
});

const CORE_DRAWER_CONFIG_FILES = [
    "quickshell/modules/drawers/DrawerEdgeSensors.qml", "quickshell/modules/drawers/DrawerHost.qml",
    "quickshell/modules/drawers/Dashboard.qml", "quickshell/modules/drawers/dashboard/PerformanceTab.qml",
    "quickshell/modules/drawers/dashboard/WeatherTab.qml", "quickshell/modules/drawers/dashboard/widgets/BatteryTank.qml",
    "quickshell/modules/drawers/dashboard/widgets/ClockCard.qml", "quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml",
    "quickshell/modules/drawers/dashboard/widgets/MediaDetails.qml", "quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml",
    "quickshell/modules/drawers/dashboard/widgets/NetworkCard.qml", "quickshell/modules/drawers/dashboard/widgets/ResourceRingsCard.qml",
    "quickshell/modules/drawers/dashboard/widgets/SmallWeatherCard.qml", "quickshell/modules/drawers/Launcher.qml",
    "quickshell/modules/drawers/launcher/LauncherCalcRow.qml", "quickshell/modules/drawers/launcher/LauncherSearchField.qml",
    "quickshell/modules/drawers/Osd.qml", "quickshell/modules/drawers/OsdPanel.qml", "quickshell/modules/drawers/PowerMenu.qml",
    "quickshell/modules/drawers/ToastCard.qml", "quickshell/modules/drawers/ToastContent.qml", "quickshell/modules/drawers/Toasts.qml",
    "quickshell/modules/drawers/WallpaperGrid.qml"
];
const CORE_DRAWER_TOKEN_FILES = [
    "quickshell/modules/drawers/BottomDrawerBackground.qml", "quickshell/modules/drawers/TopDrawerBackground.qml",
    "quickshell/modules/drawers/Flare.qml", "quickshell/modules/drawers/ControlCenterDrawer.qml",
    "quickshell/modules/drawers/ControlCenterHeader.qml", "quickshell/modules/drawers/ControlCenterMedia.qml",
    "quickshell/modules/drawers/ControlCenterNotification.qml", "quickshell/modules/drawers/ControlCenterNotifs.qml",
    "quickshell/modules/drawers/NotifBody.qml", "quickshell/modules/drawers/Osd.qml",
    "quickshell/modules/drawers/PowerActionCard.qml", "quickshell/modules/drawers/ToastContent.qml",
    "quickshell/modules/drawers/Toasts.qml", "quickshell/modules/drawers/WallpaperGrid.qml",
    "quickshell/modules/drawers/launcher/LauncherCalcRow.qml", "quickshell/modules/drawers/launcher/LauncherClipboardRow.qml",
    "quickshell/modules/drawers/launcher/LauncherResultRow.qml", "quickshell/modules/drawers/launcher/LauncherResults.qml",
    "quickshell/modules/drawers/launcher/LauncherSchemeRow.qml", "quickshell/modules/drawers/launcher/LauncherSearchField.qml"
];

test("core drawers resolve per-screen config and tokens", () => {
    for (const file of CORE_DRAWER_CONFIG_FILES) {
        assert.doesNotMatch(codeOnly(read(file)), /\bConfig\.(?!forScreen\b)/, `${file} reads global Config directly`);
        assert.ok(read(file).includes("Config.forScreen"), `${file} missing Config.forScreen`);
    }
    for (const file of CORE_DRAWER_TOKEN_FILES) {
        assert.doesNotMatch(codeOnly(read(file)), /Appearance\.(?:fonts|radii|spacing)\./, `${file} uses global tokens`);
    }
});

test("popouts resolve per-screen config and tokens", () => {
    assertNoDirectTokens("quickshell/modules/popouts");
    assertNoDirectConfig("quickshell/modules/popouts");
    assert.ok(read("quickshell/modules/popouts/PopoutHost.qml").includes("Config.forScreen"));
});

test("settings and file manager render with window-screen tokens", () => {
    assertNoDirectTokens("quickshell/modules/settings");
    assertNoDirectTokens("quickshell/modules/filemanager");
});

test("all shell QML uses screen-scoped config and per-monitor tokens", () => {
    for (const dir of ["quickshell/modules/frame", "quickshell/modules/drawers",
        "quickshell/modules/popouts", "quickshell/modules/background"]) {
        if (!fs.existsSync(path.join(root, dir))) continue;
        assertNoDirectConfig(dir);
        assertNoDirectTokens(dir);
    }
    for (const dir of ["quickshell/modules/settings", "quickshell/modules/filemanager"])
        assertNoDirectTokens(dir);
    for (const file of walk("quickshell")) {
        if (file === "quickshell/config/Appearance.qml") continue;
        assert.doesNotMatch(codeOnly(read(file)), /Appearance\.(?:fonts|radii|spacing)\./, file);
    }
});
