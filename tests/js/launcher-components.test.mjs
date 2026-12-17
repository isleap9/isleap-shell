import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("launcher state persists frequencies and apps use search rules", () => {
    const state = read("quickshell/services/LauncherState.qml");
    const apps = read("quickshell/services/Apps.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    assert.match(state, /launcher\.json/);
    assert.match(state, /parseFrequencies/);
    assert.match(state, /formatFrequencies/);
    assert.match(state, /increment\(/);
    assert.match(apps, /hiddenApps/);
    assert.match(apps, /favouriteApps/);
    assert.match(apps, /matchesRegexList/);
    assert.match(apps, /scoreFields/);
    assert.match(apps, /LauncherState/);
    assert.match(apps, /runInTerminal/);
    assert.match(apps, /terminalCommand/);
    assert.match(launcher, /parseQuery/);
    assert.match(launcher, /Apps\.search/);
});

test("launcher actions service and wiring", () => {
    const actions = read("quickshell/services/LauncherActions.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    assert.match(actions, /LauncherActions\.js|LauncherActions.js/);
    assert.match(actions, /SessionManager\.exec/);
    assert.match(actions, /DarkMode\.setDark/);
    assert.match(actions, /autocompleteRequested/);
    assert.match(actions, /enableDangerousActions/);
    assert.match(launcher, /LauncherActions/);
    assert.match(launcher, /autocompleteRequested/);
    assert.match(launcher, /function onAutocompleteRequested\s*\(/);
});

test("calculator service and row behaviour", () => {
    const calc = read("quickshell/services/Qalculate.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    assert.match(calc, /QalcParse\.qalcCommand|qalcCommand/);
    assert.match(calc, /requestId|_requestId/);
    assert.match(calc, /Calc\.evaluate/);
    assert.match(calc, /pending/);
    assert.match(calc, /startEvaluation/);
    assert.match(calc, /applyOutput/);
    assert.match(launcher, /Qalculate\.evaluate/);
    assert.match(launcher, /displayText/);
    assert.match(results, /Open in calculator/);
    assert.match(results, /clipboardText/);
});

test("scheme and variant pickers are wired", () => {
    const schemes = read("quickshell/services/Schemes.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    assert.match(schemes, /SchemeParse\.parseList/);
    assert.match(schemes, /SchemeParse\.parseCurrent/);
    assert.match(schemes, /SchemeParse\.variantsList/);
    assert.match(schemes, /"scheme", "set"/);
    assert.match(schemes, /"variant"/);
    assert.match(schemes, /test -x/);
    assert.match(launcher, /Schemes\.refresh/);
    assert.match(launcher, /Schemes\.searchSchemes/);
    assert.match(launcher, /Schemes\.searchVariants/);
    assert.match(launcher, /Schemes\.error/);
    assert.match(results, /kind === "scheme"|case "scheme"/);
    assert.match(results, /currentCheck|check/);
});

test("clipboard service and chip wiring", () => {
    const clip = read("quickshell/services/Clipboard.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    assert.match(clip, /ClipboardParse\.parseList/);
    assert.match(clip, /ClipboardParse\.copyCommand/);
    assert.match(clip, /ClipboardParse\.deleteCommand/);
    assert.match(clip, /cliphist/);
    assert.match(launcher, /Clipboard\.refresh/);
    assert.match(launcher, /Clipboard\.search/);
    assert.match(results, /kind === "clipboard"|case "clipboard"/);
    assert.match(results, /Clipboard\.remove/);
});

test("wallpaper modes converge on the grid", () => {
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const grid = read("quickshell/modules/drawers/WallpaperGrid.qml");
    assert.match(launcher, /useFuzzy\.wallpapers/);
    assert.match(launcher, /"\>wallpaper "|wallpaper/);
    assert.match(launcher, /searchField\.text/);
    assert.match(grid, /useFuzzy|scoreText|fuzzy/);
    assert.match(grid, /currentWallpaper|currentPath|Wallpaper\.wallpaper|selectedIndex/);
});

test("launcher opening guards, sensors, vim keys and chips", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    const host = read("quickshell/modules/drawers/DrawerHost.qml");
    const sensors = read("quickshell/modules/drawers/DrawerEdgeSensors.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const field = read("quickshell/modules/drawers/launcher/LauncherSearchField.qml");
    assert.match(drawers, /cfg\.launcher\.enabled/);
    assert.match(drawers, /Config\.forScreen\(/);
    assert.ok(sensors.includes("launcherHoverSensor") || host.includes("launcherHoverSensor"));
    assert.match(sensors, /dragThreshold/);
    assert.match(sensors, /showOnHover/);
    assert.match(launcher + field, /vimKeybinds/);
    assert.match(field, /Key_J|Key_N|ControlModifier/);
    assert.match(launcher, /parseQuery/);
    assert.match(field, /clear/);
});

test("launcher is split into focused components", () => {
    const main = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    const chips = read("quickshell/modules/drawers/launcher/LauncherChips.qml");
    const search = read("quickshell/modules/drawers/launcher/LauncherSearchField.qml");
    assert.match(main, /LauncherResults\s*\{/);
    assert.match(main, /LauncherChips\s*\{/);
    assert.match(main, /LauncherSearchField\s*\{/);
    assert.match(results, /ListView\s*\{/);
    assert.match(results, /signal indexHovered/);
    assert.match(results, /signal activated/);
    assert.match(chips, /signal selected/);
    assert.match(search, /TextInput\s*\{/);
    assert.match(search, /function focusInput/);
    for (const file of ["quickshell/modules/drawers/Launcher.qml", "quickshell/modules/drawers/launcher/LauncherResults.qml", "quickshell/modules/drawers/launcher/LauncherChips.qml", "quickshell/modules/drawers/launcher/LauncherSearchField.qml"]) {
        const lines = read(file).trimEnd().split("\n").length;
        assert.ok(lines <= 300, `${file}: ${lines} lines`);
    }
});
