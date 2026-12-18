import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const settingsRel = "quickshell/modules/settings";
const settingsRoot = path.join(root, settingsRel);

const pagesRel = `${settingsRel}/SettingsPages.js`;
const searchRel = `${settingsRel}/SettingsSearch.js`;
const loaderRel = `${settingsRel}/SettingsPageLoader.qml`;
const defaultsRel = `${settingsRel}/SettingsDefaults.js`;
const editorsRel = `${settingsRel}/SettingsEditors.js`;
const scopeRel = "quickshell/services/SettingsScope.qml";

const toastFlags = [
    "configLoaded", "chargingChanged", "gameModeChanged", "dndChanged",
    "audioOutputChanged", "audioInputChanged", "capsLockChanged", "numLockChanged",
    "kbLayoutChanged", "kbLimit", "vpnChanged", "nowPlaying"
];

const quickToggleIds = [
    "wifi", "bluetooth", "mic", "settings", "gameMode", "wallpaperPlaying", "dnd", "vpn"
];

const liveConfigKeys = [
    // Appearance / theming / fonts
    "appearance.mode", "appearance.schemeType", "appearance.schemeName", "appearance.schemeFlavour",
    "appearance.contrast", "appearance.avatar", "appearance.animScale", "appearance.curvePreset",
    "appearance.frameThickness", "appearance.frameRadius", "appearance.wallpaperDir",
    "appearance.fontUi", "appearance.fontMono",
    ...["quickshell", "hyprland", "kitty", "starship", "gtkqt", "btop"].map(key => `theming.apply.${key}`),
    // Background (including per-monitor wallpaper rendering)
    "background.enabled", "background.wallpaperEnabled", "background.wallpaperTransition",
    "background.desktopClock.enabled", "background.desktopClock.scale", "background.desktopClock.position",
    "background.desktopClock.invertColors", "background.desktopClock.background.enabled",
    "background.desktopClock.background.opacity", "background.desktopClock.shadow.enabled",
    "background.desktopClock.shadow.opacity", "background.desktopClock.shadow.blur",
    "background.visualiser.enabled", "background.visualiser.autoHide", "background.visualiser.rounding",
    "background.visualiser.spacing", "background.visualiser.centerGap",
    // Bar
    "bar.edge", "bar.thickness", "bar.autoHide", "bar.showOnHover", "bar.dragThreshold",
    "bar.modules", "bar.disabled", "bar.workspaceStyle", "bar.workspaceCount", "bar.clockFormat",
    "bar.showDate",
    "bar.popouts.activeWindow", "bar.popouts.tray", "bar.popouts.statusIcons",
    "bar.workspaces.activeIndicator", "bar.workspaces.activeTrail", "bar.workspaces.occupiedBg",
    "bar.workspaces.showUnoccupied", "bar.workspaces.perMonitor", "bar.workspaces.showWindows",
    "bar.workspaces.maxWindowIcons", "bar.workspaces.showWindowsOnSpecialWorkspaces",
    "bar.workspaces.displayType", "bar.workspaces.specialDisplayType", "bar.workspaces.label",
    "bar.workspaces.occupiedLabel", "bar.workspaces.activeLabel", "bar.workspaces.capitalisation",
    "bar.workspaces.workspaceIcons", "bar.workspaces.specialWorkspaceIcons", "bar.workspaces.windowIcons",
    "bar.workspaces.ignoredTags",
    "bar.activeWindow.showTitle", "bar.activeWindow.showOnHover", "bar.activeWindow.compact",
    "bar.activeWindow.inverted",
    "bar.tray.background", "bar.tray.recolour", "bar.tray.compact", "bar.tray.iconSubs",
    "bar.tray.hiddenIcons",
    "bar.clock.background", "bar.clock.showIcon", "bar.clock.showSeconds",
    "bar.statusIcons", "bar.statusDisabled",
    "bar.scrollActions.workspaces", "bar.scrollActions.volume", "bar.scrollActions.brightness",
    // Monitors / drawers / sidebar / utilities / osd / notifications / session
    "monitors.main", "monitors.barHidden", "monitors.popups",
    "drawers.openOnHover", "drawers.hoverDelayMs", "drawers.launcherWidth", "drawers.controlCenterWidth",
    "sidebar.enabled", "sidebar.showOnHover", "sidebar.minHoverThreshold", "sidebar.dragThreshold",
    "utilities.enabled", "utilities.showOnHover", "utilities.maxToasts",
    "utilities.cards.keepAwake", "utilities.cards.recorder", "utilities.cards.quickToggles",
    "utilities.quickToggles",
    "utilities.toasts.fullscreen",
    ...toastFlags.map(key => `utilities.toasts.${key}`),
    "utilities.vpn.enabled", "utilities.vpn.selectedProvider", "utilities.vpn.providers",
    "utilities.gameMode.options",
    "osd.enabled", "osd.hideDelay", "osd.enableBrightness", "osd.enableMicrophone", "osd.showOnHover",
    "notifications.position", "notifications.timeoutMs", "notifications.doNotDisturb",
    "notifications.expire", "notifications.fullscreen", "notifications.fullscreenExpireTimeout",
    "notifications.actionOnClick", "notifications.clearThreshold", "notifications.expandThreshold",
    "notifications.groupPreviewNum", "notifications.openExpanded",
    "session.enabled", "session.dragThreshold", "session.vimKeybinds",
    "session.icons.logout", "session.icons.shutdown", "session.icons.hibernate", "session.icons.reboot",
    "session.commands.logout", "session.commands.shutdown", "session.commands.hibernate",
    "session.commands.reboot",
    // Launcher
    "launcher.maxResults", "launcher.showChips", "launcher.enabled", "launcher.showOnHover",
    "launcher.specialPrefix", "launcher.enableDangerousActions", "launcher.dragThreshold",
    "launcher.vimKeybinds", "launcher.favouriteApps", "launcher.hiddenApps",
    "launcher.prefixes.actions", "launcher.prefixes.calc", "launcher.prefixes.emoji",
    "launcher.useFuzzy.apps", "launcher.useFuzzy.actions", "launcher.useFuzzy.schemes",
    "launcher.useFuzzy.variants", "launcher.useFuzzy.wallpapers", "launcher.actions",
    "launcher.wallpapers.dir", "launcher.wallpapers.columns", "launcher.wallpapers.rows",
    "launcher.wallpapers.aspect", "launcher.wallpapers.showPalettePreview",
    // Dashboard
    "dashboard.enabled", "dashboard.openOnHover", "dashboard.showOnHover", "dashboard.dragThreshold",
    "dashboard.mediaUpdateInterval", "dashboard.showDashboard", "dashboard.showMedia",
    "dashboard.showPerformance", "dashboard.showWeather", "dashboard.showClockSeconds",
    "dashboard.weather.enabled", "dashboard.weather.city", "dashboard.weather.lat",
    "dashboard.weather.lon", "dashboard.weather.unit", "dashboard.weather.refreshMin",
    "dashboard.resources.intervalMs", "dashboard.resources.show", "dashboard.resources.sparklines",
    "dashboard.resources.barModule",
    "dashboard.performance.showCpu", "dashboard.performance.showGpu", "dashboard.performance.showMemory",
    "dashboard.performance.showStorage", "dashboard.performance.showNetwork",
    "dashboard.performance.showBattery",
    // Files / apps / power / language / services / nexus / paths
    "fileManager.startDir", "fileManager.view", "fileManager.showHidden", "fileManager.showPreview",
    "fileManager.sortBy", "fileManager.sortDescending",
    "general.logo", "general.apps.terminal", "general.apps.audio", "general.apps.playback",
    "general.apps.explorer",
    "general.idle.inhibitWhenAudio", "general.idle.inhibitWhenCharging", "general.idle.lockBeforeSleep",
    "general.idle.timeouts", "general.battery.criticalLevel", "general.battery.warnLevels",
    "general.mediaGifSpeedAdjustment", "general.sessionGifSpeed",
    "services.weather", "services.battery", "services.weatherLocation", "services.weatherUnits",
    "services.dataUnits", "services.clockFormat", "services.lyricsBackend", "services.defaultPlayer",
    "services.playerAliases", "services.visualiserBars", "services.audioIncrement",
    "services.brightnessIncrement", "services.maxVolume",
    "nexus.networkRescanInterval",
    "paths.lyricsDir", "paths.sessionGif", "paths.mediaGif", "paths.noNotifsPic"
];

const tokenBundles = [
    {
        prefix: "radii.",
        file: "pages/tokens/RadiiCard.qml",
        arrays: { keys: ["iconHover", "small", "medium", "card", "cardLarge", "drawer", "flare"] }
    },
    {
        prefix: "spacing.",
        file: "pages/tokens/SpacingCard.qml",
        arrays: { keys: ["xs", "sm", "md", "lg", "xl", "xxl"] }
    },
    {
        prefix: "fonts.",
        file: "pages/tokens/TypographyCard.qml",
        arrays: {
            sizeKeys: ["body", "secondary", "caption", "sectionTitle", "pageTitle", "clock", "terminal"],
            weightKeys: ["weightLight", "weightRegular", "weightMedium"]
        }
    },
    {
        prefix: "anim.",
        file: "pages/tokens/MotionTokensCard.qml",
        arrays: {
            durationKeys: [
                "small", "normal", "large", "extraLarge", "fastSpatial",
                "defaultSpatial", "slowSpatial", "fastEffects", "defaultEffects", "slowEffects"
            ],
            curveKeys: [
                "emphasized", "emphasizedAccel", "emphasizedDecel", "standard", "standardAccel",
                "standardDecel", "fastSpatial", "defaultSpatial", "slowSpatial", "fastEffects",
                "defaultEffects", "slowEffects"
            ]
        },
        curvePrefix: "anim.curves."
    }
];

const inertKeys = [
    "appearance.transparency.*",
    "appearance.customSeed",
    "general.language",
    "general.showOverFullscreen",
    "background.desktopClock.background.blur",
    "background.visualiser.blur",
    "nexus.wallpapersPerRow",
    "nexus.maxNetworksShown",
    "launcher.maxWallpapers",
    "services.smartScheme",
    "services.sensorUnits",
    "services.gpuType",
    "lock.*",
    "paths.lockNoNotifsPic"
];

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function loadLibrary(rel) {
    const source = read(rel).replace(/^\s*\.pragma\s+library\s*$/m, "");
    const context = {};
    vm.createContext(context);
    vm.runInContext(source, context, { filename: rel });
    return context;
}

function walk(dir, out = []) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(full, out);
        else if (entry.name.endsWith(".qml") || entry.name.endsWith(".js")) out.push(full);
    }
    return out;
}

function relOf(file) {
    return path.relative(root, file).split(path.sep).join("/");
}

function escapeRegex(text) {
    return String(text).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function stripComments(src) {
    let out = "";
    let quote = "";
    for (let i = 0; i < src.length; i++) {
        const ch = src[i];
        const next = src[i + 1];
        if (quote.length > 0) {
            out += ch;
            if (ch === "\\" && i + 1 < src.length) {
                out += src[++i];
                continue;
            }
            if (ch === quote) quote = "";
            continue;
        }
        if (ch === '"' || ch === "'" || ch === "`") {
            quote = ch;
            out += ch;
            continue;
        }
        if (ch === "/" && next === "/") {
            while (i < src.length && src[i] !== "\n") i++;
            out += "\n";
            continue;
        }
        if (ch === "/" && next === "*") {
            i += 2;
            while (i < src.length && !(src[i] === "*" && src[i + 1] === "/")) i++;
            i++;
            out += " ";
            continue;
        }
        out += ch;
    }
    return out;
}

function bracketAfter(src, marker) {
    const start = src.indexOf(marker);
    assert.ok(start >= 0, `missing ${marker}`);
    const open = src.indexOf("[", start + marker.length);
    assert.ok(open >= 0, `missing [ after ${marker}`);
    let depth = 0;
    for (let i = open; i < src.length; i++) {
        if (src[i] === "[") depth++;
        else if (src[i] === "]") {
            depth--;
            if (depth === 0)
                return src.slice(open + 1, i);
        }
    }
    assert.fail(`unclosed [ after ${marker}`);
}

function blockAfter(src, start) {
    const open = src.indexOf("{", start);
    assert.ok(open >= 0, `missing block after ${start}`);
    let depth = 0;
    for (let i = open; i < src.length; i++) {
        if (src[i] === "{") depth++;
        else if (src[i] === "}") {
            depth--;
            if (depth === 0)
                return src.slice(open + 1, i);
        }
    }
    assert.fail(`unclosed block after ${start}`);
}

function functionBody(src, header) {
    const start = src.indexOf(header);
    if (start < 0) return null;
    return blockAfter(src, start + header.length);
}

function hasPath(obj, dottedPath) {
    let current = obj;
    for (const part of dottedPath.split(".")) {
        if (current === null || typeof current !== "object" || !(part in current))
            return false;
        current = current[part];
    }
    return true;
}

const allSettingsFiles = walk(settingsRoot);
const settingsQmlFiles = allSettingsFiles.filter(file => file.endsWith(".qml"));
const settingsSources = new Map(allSettingsFiles.map(file => [relOf(file), stripComments(fs.readFileSync(file, "utf8"))]));
const qmlSources = settingsQmlFiles.map(file => settingsSources.get(relOf(file)));
const allQmlText = qmlSources.join("\n");
const allSettingsText = [...settingsSources.values()].join("\n");

const catalog = loadLibrary(pagesRel).pages;
const search = loadLibrary(searchRel);
const defaults = loadLibrary(defaultsRel);

function activeConfigPattern(key) {
    const esc = escapeRegex(key);
    return new RegExp(
        `(?:^|[^A-Za-z0-9_])scopePath\\s*:\\s*["']${esc}["']` +
        `|(?:^|[^A-Za-z0-9_])(?:Config|cfg|SettingsScope\\.config)\\.${esc}(?![A-Za-z0-9_])`
    );
}

function activeInertPattern(key) {
    const wildcard = key.endsWith(".*");
    const base = wildcard ? key.slice(0, -2) : key;
    const esc = escapeRegex(base);
    const suffix = wildcard ? `(?:\\.[A-Za-z0-9_]+|\\b)` : `(?![A-Za-z0-9_])`;
    return new RegExp(
        `(?:Config|cfg|SettingsScope\\.config)\\.${esc}${suffix}` +
        `|scopePath\\s*:\\s*["']${esc}(?:\\.[A-Za-z0-9_]+|\\.\\*)?["']`
    );
}

test("all catalog pages have a SettingsPageLoader component backed by an existing page file", () => {
    const loader = read(loaderRel);
    assert.ok(Array.isArray(catalog) && catalog.length > 0, "catalog must not be empty");

    const components = new Map();
    const componentRe = /Component\s*\{\s*id:\s*(\w+)\s*;?\s*(\w+)\s*\{/g;
    let componentMatch;
    while ((componentMatch = componentRe.exec(loader))) {
        const [, id, type] = componentMatch;
        const body = blockAfter(loader, componentMatch.index);
        assert.ok(body.includes(`${type} {`), `component ${id} body must instantiate ${type}`);
        components.set(id, type);
    }

    for (const page of catalog) {
        const caseMatch = new RegExp(`case\\s+"${escapeRegex(page.id)}":\\s*return\\s+(\\w+)\\s*;`).exec(loader);
        assert.ok(caseMatch, `loader missing case for ${page.id}`);
        const componentId = caseMatch[1];
        assert.ok(components.has(componentId), `loader case for ${page.id} returns unknown component ${componentId}`);
        const type = components.get(componentId);
        const pageFile = path.join(root, `${settingsRel}/pages/${type}.qml`);
        assert.ok(fs.existsSync(pageFile), `${page.id}: missing ${relOf(pageFile)}`);
    }

    assert.ok(components.has("placeholderComp"), "loader must keep the placeholder fallback component");
    assert.match(loader, /default:\s*return\s+placeholderComp\s*;/);
});

test("every search entry references a real catalog page and every catalog page is indexed", () => {
    const ids = new Set(catalog.map(page => page.id));
    assert.equal(ids.size, catalog.length, "catalog has duplicate page ids");
    for (const entry of search.entries) {
        assert.ok(ids.has(entry.page), `search entry references unknown page ${entry.page}`);
        for (const field of ["title", "description", "keywords"])
            assert.ok(typeof entry[field] === "string" && entry[field].trim().length > 0, `${entry.page}: empty ${field}`);
    }
    for (const id of ids)
        assert.ok(search.entries.some(entry => entry.page === id), `catalog page ${id} has no search entries`);
});

test("every live config key from the parity sheet is wired into non-comment settings QML", () => {
    assert.ok(liveConfigKeys.length > 200, "live manifest should be comprehensive");
    assert.equal(new Set(liveConfigKeys).size, liveConfigKeys.length, "live manifest has duplicates");

    const missing = liveConfigKeys.filter(key => !activeConfigPattern(key).test(allQmlText));
    assert.deepEqual(missing, [], `live config keys without active settings controls: ${missing.join(", ")}`);
});

test("literal scopePath values only reference live manifest keys", () => {
    const live = new Set(liveConfigKeys);
    const literal = new Set();
    const re = /scopePath\s*:\s*["']([^"']+)["'](?!\s*\+)/g;
    for (const source of qmlSources) {
        let match;
        while ((match = re.exec(source))) {
            if (match[1].length > 0)
                literal.add(match[1]);
        }
    }
    assert.ok(literal.size > 100, "expected many scopePath markers in settings QML");
    const unknown = [...literal].filter(key => !live.has(key));
    assert.deepEqual(unknown, [], `scopePath markers outside the live manifest: ${unknown.join(", ")}`);
});

test("token bundles cover every radii, spacing, fonts and anim/curve path with scoped token writes", () => {
    const tokens = loadLibrary("quickshell/config/Tokens.js");
    const tokenDefaults = tokens.getDefaults();

    for (const bundle of tokenBundles) {
        const rel = `${settingsRel}/${bundle.file}`;
        const source = settingsSources.get(rel);
        assert.ok(source, `missing ${rel}`);

        const prefixEsc = escapeRegex(bundle.prefix);
        for (const [property, keys] of Object.entries(bundle.arrays)) {
            const parsed = vm.runInNewContext(`[${bracketAfter(source, `property var ${property}:`)}]`, {});
            assert.deepEqual([...parsed], keys, `${bundle.file}: ${property} keys changed`);
            if (bundle.curvePrefix && property === "curveKeys")
                continue;
            for (const key of keys) {
                const fullPath = `${bundle.prefix}${key}`;
                assert.ok(hasPath(tokenDefaults, fullPath), `Tokens.js defaults missing ${fullPath}`);
            }
        }

        assert.match(source, new RegExp(`scopePath\\s*:\\s*"${prefixEsc}"\\s*\\+`), `${bundle.file}: missing dynamic scopePath`);
        assert.match(source, new RegExp(`SettingsScope\\.tokenValue\\(\\s*"${prefixEsc}"\\s*\\+`), `${bundle.file}: missing tokenValue read`);
        assert.match(source, new RegExp(`SettingsScope\\.setToken\\(\\s*"${prefixEsc}"\\s*\\+`), `${bundle.file}: missing setToken write`);
        assert.ok(source.includes('scopeKind: "token"'), `${bundle.file}: token rows need scopeKind`);

        if (bundle.curvePrefix) {
            const curveKeys = bundle.arrays.curveKeys;
            for (const key of curveKeys) {
                const fullPath = `${bundle.curvePrefix}${key}`;
                assert.ok(hasPath(tokenDefaults, fullPath), `Tokens.js defaults missing ${fullPath}`);
            }
            const curveEsc = escapeRegex(bundle.curvePrefix);
            assert.match(source, new RegExp(`scopePath\\s*:\\s*"${curveEsc}"\\s*\\+`), `${bundle.file}: missing curve scopePath`);
            assert.match(source, new RegExp(`SettingsScope\\.tokenValue\\(\\s*"${curveEsc}"\\s*\\+`), `${bundle.file}: missing curve read`);
            const validBody = blockAfter(source, source.indexOf("if (parsed.valid)"));
            assert.match(validBody, new RegExp(`SettingsScope\\.setToken\\(\\s*"${curveEsc}"`), `${bundle.file}: curve write must be guarded by valid parse`);
        }
    }
});

test("quick toggle ids, toast flags and VPN/game-mode editors cover their documented bundles", () => {
    const editors = loadLibrary(editorsRel);
    assert.deepEqual([...editors.quickToggleIds], quickToggleIds, "SettingsEditors.quickToggleIds must match live ids");

    const quickEditor = read(`${settingsRel}/editors/QuickTogglesEditor.qml`);
    for (const id of quickToggleIds)
        assert.match(quickEditor, new RegExp(`id:\\s*"${escapeRegex(id)}"`), `QuickTogglesEditor missing ${id}`);

    for (const flag of toastFlags) {
        const key = `utilities.toasts.${flag}`;
        assert.ok(activeConfigPattern(key).test(allQmlText), `toast flag ${key} is not wired`);
    }

    const vpnEditor = read(`${settingsRel}/editors/VpnProvidersEditor.qml`);
    for (const field of ["id", "name", "displayName", "interface", "connectCmd", "disconnectCmd"])
        assert.ok(vpnEditor.includes(`source.${field}`), `VpnProvidersEditor missing provider field ${field}`);

    const gameModeEditor = read(`${settingsRel}/editors/GameModeOptionsEditor.qml`);
    assert.match(gameModeEditor, /signal\s+edited\s*\(/);
    assert.ok(activeConfigPattern("utilities.gameMode.options").test(allQmlText), "gameMode.options is not wired");

    const editorFiles = walk(path.join(settingsRoot, "editors")).filter(file => file.endsWith(".qml"));
    assert.ok(editorFiles.length >= 10, "expected all focused editor components to exist");
    for (const file of editorFiles) {
        const name = path.basename(file, ".qml");
        const used = settingsQmlFiles.some(other => other !== file && fs.readFileSync(other, "utf8").includes(`${name} {`));
        assert.ok(used, `editor ${name} is not mounted by any settings page/card`);
    }
});

test("inert keys are not wired as active controls or scope targets", () => {
    for (const key of inertKeys) {
        const re = activeInertPattern(key);
        assert.doesNotMatch(
            allSettingsText,
            re,
            `inert key ${key} must not be exposed as an active control, write or scopePath`
        );
    }
    // Live shadow blur must remain distinct from the inert backdrop blur flags.
    assert.ok(activeConfigPattern("background.desktopClock.shadow.blur").test(allQmlText), "clock shadow blur must stay live");
});

test("perScreen metadata matches SettingsScope usage and resetPage guards", () => {
    const loader = read(loaderRel);
    const componentTypes = new Map();
    const componentRe = /Component\s*\{\s*id:\s*(\w+)\s*;?\s*(\w+)\s*\{/g;
    let match;
    while ((match = componentRe.exec(loader)))
        componentTypes.set(match[1], match[2]);

    for (const page of catalog) {
        assert.equal(typeof page.perScreen, "boolean", `${page.id}: perScreen must be a boolean`);
        const caseMatch = new RegExp(`case\\s+"${escapeRegex(page.id)}":\\s*return\\s+(\\w+)\\s*;`).exec(loader);
        assert.ok(caseMatch, `loader missing case for ${page.id}`);
        const type = componentTypes.get(caseMatch[1]);
        const pageRel = `${settingsRel}/pages/${type}.qml`;
        const files = [pageRel];
        const cardDir = path.join(settingsRoot, "pages", page.id);
        if (fs.existsSync(cardDir)) {
            for (const entry of fs.readdirSync(cardDir).sort())
                if (entry.endsWith(".qml")) files.push(`${settingsRel}/pages/${page.id}/${entry}`);
        }
        const source = files.map(rel => settingsSources.get(rel)).join("\n");
        const pageSource = settingsSources.get(pageRel);
        assert.ok(pageSource !== undefined, `${pageRel} missing`);

        const resetBody = functionBody(pageSource, "function resetPage(): void");
        if (page.id === "about") {
            assert.equal(page.resettable, false, "about stays not resettable");
        } else {
            assert.ok(resetBody !== null, `${page.id}: missing resetPage()`);
        }

        if (page.perScreen) {
            if (page.id === "tokens") {
                assert.match(source, /SettingsScope\.tokenValue\(/, "tokens page must use scoped token reads");
                assert.match(source, /SettingsScope\.setToken\(/, "tokens page must use scoped token writes");
                assert.match(source, /SettingsScope\.config\b/, "tokens typography must use scoped config for font families");
                assert.match(source, /scopeKind:\s*"token"/, "tokens page must mark token rows");
            } else {
                assert.match(
                    source,
                    /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/,
                    `${page.id}: perScreen page/cards must bind SettingsScope.config`
                );
            }
            assert.match(source, /scopePath\s*:/, `${page.id}: perScreen page must expose scope markers`);
            assert.match(
                resetBody || "",
                /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return\s*;/,
                `${page.id}: perScreen resetPage must guard monitor scope`
            );
        } else {
            assert.doesNotMatch(
                source,
                /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/,
                `${page.id}: global page must not declare scoped cfg`
            );
            assert.doesNotMatch(source, /SettingsScope\.config\b/, `${page.id}: global page must not use SettingsScope.config`);
            assert.doesNotMatch(source, /SettingsScope\.(?:tokenValue|setToken)\(/, `${page.id}: global page must not use token helpers`);
        }
    }
});

test("scope APIs and SettingsScope contract are present", () => {
    const checks = [
        ["quickshell/config/Config.qml", [
            "function forScreen(", "function screenError(", "function resetScreenOption(",
            "function resetScreen(", "function isGlobalOnly(", "function hasScreenOverride(",
            "property bool loaded", "property string loadError"
        ]],
        ["quickshell/config/Appearance.qml", [
            "function forScreen(", "function screenError(", "function tokenValue(",
            "function setToken(", "function hasTokenOverride(", "function resetOption(",
            "function resetScreen(", "function isGlobalOnly(", "property string loadError"
        ]],
        [scopeRel, [
            "property string screen", "property var screens", "property bool isScreen",
            "property var config", "property var tokens", "property string configError",
            "property string tokenError", "property string error", "property bool readOnly",
            "function select(", "function isGlobalOnly(", "function isOverridden(",
            "function resetOverride(", "function resetMonitor(", "function tokenValue(", "function setToken("
        ]],
        ["quickshell/config/Tokens.js", [
            "function validValue(", "function hasOverride(", "function resolveValue(", "function isGlobalOnly("
        ]]
    ];
    for (const [rel, needles] of checks) {
        const src = read(rel);
        for (const needle of needles) {
            assert.ok(src.includes(needle), `${rel} missing ${needle}`);
        }
    }
});

test("resetPage functions only reference defaults that exist in SettingsDefaults.js", () => {
    const pageFiles = fs.readdirSync(path.join(settingsRoot, "pages"))
        .filter(name => name.endsWith(".qml"))
        .map(name => `${settingsRel}/pages/${name}`)
        .sort();
    let checkedAssignments = 0;

    for (const rel of pageFiles) {
        const src = settingsSources.get(rel);
        const resetBody = functionBody(src, "function resetPage(): void");
        if (!resetBody)
            continue;

        const aliases = new Map();
        const aliasRe = /const\s+(\w+)\s*=\s*JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.([A-Za-z0-9_.]+)\s*\)\s*\)/g;
        let aliasMatch;
        while ((aliasMatch = aliasRe.exec(resetBody)))
            aliases.set(aliasMatch[1], aliasMatch[2]);

        const assignRe = /Config\.([A-Za-z0-9_.]+)\s*=\s*([^;\n]+);/g;
        let assignMatch;
        while ((assignMatch = assignRe.exec(resetBody))) {
            const configPath = assignMatch[1];
            let rhs = assignMatch[2].trim().replace(/\.slice\(\)$/, "");
            let defaultPath = null;
            if (rhs.startsWith("Defaults.")) {
                defaultPath = rhs.slice("Defaults.".length);
            } else if (aliases.has(rhs)) {
                defaultPath = aliases.get(rhs);
            } else {
                const dot = rhs.indexOf(".");
                if (dot > 0 && aliases.has(rhs.slice(0, dot)))
                    defaultPath = `${aliases.get(rhs.slice(0, dot))}.${rhs.slice(dot + 1)}`;
            }
            if (!defaultPath)
                continue;
            checkedAssignments++;
            assert.ok(
                hasPath(defaults, defaultPath),
                `${rel}: Config.${configPath} resets from missing Defaults.${defaultPath}`
            );
        }
    }

    assert.ok(checkedAssignments > 100, `expected to verify reset defaults for many controls, saw ${checkedAssignments}`);
});

test("every multi-write resetPage wraps all Config writes in Config.batchUpdate", () => {
    const pageFiles = fs.readdirSync(path.join(settingsRoot, "pages"))
        .filter(name => name.endsWith(".qml"))
        .map(name => `${settingsRel}/pages/${name}`)
        .sort();
    let checkedPages = 0;

    for (const rel of pageFiles) {
        const src = settingsSources.get(rel);
        const resetBody = functionBody(src, "function resetPage(): void");
        if (!resetBody)
            continue;
        const assignments = resetBody.match(/\bConfig\.[A-Za-z0-9_.]+\s*=/g) || [];
        if (assignments.length <= 1)
            continue;
        checkedPages++;
        assert.match(
            resetBody,
            /Config\.batchUpdate\(/,
            `${rel}: resetPage with ${assignments.length} Config writes must use Config.batchUpdate`
        );
        const batchBody = blockAfter(resetBody, resetBody.indexOf("Config.batchUpdate("));
        const inside = batchBody.match(/\bConfig\.[A-Za-z0-9_.]+\s*=/g) || [];
        assert.equal(
            inside.length,
            assignments.length,
            `${rel}: all Config reset writes must be inside Config.batchUpdate`
        );
    }

    assert.ok(checkedPages >= 15, `expected many multi-write reset pages, saw ${checkedPages}`);
});

test("settings reset runtime smoke script is executable and covers the batched reset pages", () => {
    const rel = "tests/settings-reset-runtime-smoke.sh";
    const file = path.join(root, rel);
    assert.ok(fs.existsSync(file), `${rel} should exist`);
    assert.ok((fs.statSync(file).mode & 0o111) !== 0, `${rel} must be executable`);
    assert.ok(fs.existsSync(path.join(root, "tests/fixtures/settings-reset-probe/shell.qml")), "missing reset probe shell");
    assert.ok(fs.existsSync(path.join(root, "tests/fixtures/settings-reset-probe/checks.py")), "missing reset probe checks");
    const src = fs.readFileSync(file, "utf8");
    assert.match(src, /^#!\/usr\/bin\/env bash/);
    assert.match(src, /mktemp\s+-d/);
    assert.match(src, /export HOME="\$TMP\/home"/);
    for (const page of ["appearance", "animations", "wallpaper", "background", "sidebar",
        "osd", "session", "apps", "language", "files", "tokens"])
        assert.match(src, new RegExp(`reset_page\\s+${page}\\s+`), `reset probe missing page ${page}`);
    assert.match(src, /grep -E "ERROR\|WARN"/, "reset probe must fail on unclean logs");
});

test("settings smoke script is executable and covers every catalog page in isolation", () => {
    const rel = "tests/settings-smoke.sh";
    const file = path.join(root, rel);
    assert.ok(fs.existsSync(file), `${rel} should exist`);
    const stat = fs.statSync(file);
    assert.ok((stat.mode & 0o111) !== 0, `${rel} must be executable`);
    const src = fs.readFileSync(file, "utf8");
    assert.match(src, /^#!\/usr\/bin\/env bash/);
    assert.match(src, /tests\/run-shell\.sh/);

    // Isolated config/state: never touch the real user directories.
    assert.match(src, /mktemp\s+-d/);
    assert.match(src, /export HOME="\$TMP\/home"/);
    assert.match(src, /export XDG_CONFIG_HOME="\$TMP\/config"/);
    assert.match(src, /export XDG_STATE_HOME="\$TMP\/state"/);
    assert.match(src, /ln -s "\$REPO" "\$HOME\/Documents\/GitHub\/isleap-shell"/);
    assert.match(src, /"general":\{\},"lock":\{\},"utilities":\{\}/);
    assert.match(src, /launcher\.json/);

    assert.match(src, /ipc settings open/);
    assert.match(src, /ipc settings showPage "\$id"/);
    assert.match(src, /ipc settings isOpen/);
    assert.match(src, /ipc settings close/);

    const loop = /for id in ([^;]+); do/.exec(src);
    assert.ok(loop, `${rel} must loop over page ids`);
    const ids = loop[1].trim().split(/\s+/);
    assert.deepEqual(ids, catalog.map(page => page.id), "smoke page loop must match the catalog ids and order");
});
