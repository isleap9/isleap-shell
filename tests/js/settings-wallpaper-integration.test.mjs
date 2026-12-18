import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const pageRel = "quickshell/modules/settings/pages/BackgroundPage.qml";
const cardsDirRel = "quickshell/modules/settings/pages/background";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";
const scopeRel = "quickshell/services/SettingsScope.qml";
const rowRel = "quickshell/components/SettingRow.qml";
const badgeRel = "quickshell/modules/settings/ScopeOverrideBadge.qml";
const contentRel = "quickshell/modules/settings/SettingsContent.qml";
const headerRel = "quickshell/modules/settings/SettingsHeader.qml";
const screenConfigRel = "quickshell/config/ScreenConfig.js";
const transitionRel = "quickshell/services/WallpaperTransition.js";

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function lineCount(src) {
    return src.endsWith("\n") ? src.slice(0, -1).split("\n").length : src.split("\n").length;
}

function escapeRegex(text) {
    return String(text).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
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
    assert.ok(start >= 0, `missing ${header}`);
    return blockAfter(src, start + header.length);
}

function loadLibrary(rel) {
    const source = read(rel).replace(/^\s*\.pragma\s+library\s*$/m, "");
    const context = {};
    vm.createContext(context);
    vm.runInContext(source, context, { filename: rel });
    return context;
}

function backgroundFiles() {
    const files = [pageRel];
    const dir = path.join(root, cardsDirRel);
    if (fs.existsSync(dir)) {
        for (const name of fs.readdirSync(dir).sort()) {
            if (name.endsWith(".qml"))
                files.push(path.posix.join(cardsDirRel, name));
        }
    }
    return files;
}

function backgroundSource() {
    return backgroundFiles().map(read).join("\n");
}

function rowBlock(src, scopePath) {
    const finder = /SettingRow\s*\{/g;
    let match;
    while ((match = finder.exec(src))) {
        const body = blockAfter(src, match.index);
        if (new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`).test(body))
            return body;
    }
    assert.fail(`missing SettingRow with scopePath ${scopePath}`);
}

test("BackgroundPage and its cards stay within 300 lines and scope every background row", () => {
    const files = backgroundFiles();
    for (const rel of files) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
        if (src.includes("scopePath:"))
            assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/, `${rel}: scoped rows need cfg: SettingsScope.config`);
    }

    const combined = backgroundSource();
    assert.match(combined, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(combined, /title:\s*"Wallpaper rendering"/);

    const keys = [
        "background.enabled",
        "background.wallpaperEnabled",
        "background.wallpaperTransition"
    ];
    for (const key of keys) {
        const row = rowBlock(combined, key);
        assert.match(row, new RegExp(`scopePath:\\s*"${escapeRegex(key)}"`), `${key}: missing scopePath`);
        assert.match(row, new RegExp(`\\bcfg\\.${escapeRegex(key)}\\b`), `${key}: must read/write scoped cfg`);
        assert.doesNotMatch(row, /\bConfig\./, `${key}: row must not bypass scoped cfg with Config`);
    }

    const enabledRow = rowBlock(combined, "background.enabled");
    assert.match(enabledRow, /M3Switch\s*\{/);
    assert.match(enabledRow, /checked:\s*cfg\.background\.enabled/);
    assert.match(enabledRow, /onToggled:\s*checked\s*=>\s*cfg\.background\.enabled\s*=\s*checked/);

    const wallpaperRow = rowBlock(combined, "background.wallpaperEnabled");
    assert.match(wallpaperRow, /label:\s*"In-shell wallpaper"/);
    assert.match(wallpaperRow, /M3Switch\s*\{/);
    assert.match(wallpaperRow, /checked:\s*cfg\.background\.wallpaperEnabled/);
    assert.match(wallpaperRow, /onToggled:\s*checked\s*=>\s*cfg\.background\.wallpaperEnabled\s*=\s*checked/);

    const transitionRow = rowBlock(combined, "background.wallpaperTransition");
    assert.match(transitionRow, /label:\s*"Transition"/);
    assert.match(transitionRow, /SettingDropdown\s*\{/);
    assert.match(transitionRow, /options:\s*WallpaperTransition\.options/);
    assert.match(transitionRow, /current:\s*WallpaperTransition\.normalize\(\s*cfg\.background\.wallpaperTransition\s*\)/);
    assert.match(transitionRow, /onSelected:\s*value\s*=>\s*cfg\.background\.wallpaperTransition\s*=\s*value\b/);
});

test("WallpaperTransition import resolves and dropdown uses canonical options and normalize", () => {
    const files = backgroundFiles();
    const importRe = /import\s+["']([^"']*WallpaperTransition\.js)["']\s+as\s+WallpaperTransition/;
    const matches = [];
    for (const rel of files) {
        const src = read(rel);
        const match = importRe.exec(src);
        if (match)
            matches.push({ rel, spec: match[1] });
    }
    assert.equal(matches.length, 1, "exactly one background source must import WallpaperTransition.js as WallpaperTransition");
    const { rel, spec } = matches[0];
    const resolved = path.resolve(path.dirname(path.join(root, rel)), spec);
    assert.equal(resolved, path.join(root, transitionRel), "WallpaperTransition import must resolve to services/WallpaperTransition.js");
    assert.ok(fs.existsSync(resolved), `missing ${transitionRel}`);

    const T = loadQmlLibrary(resolved, ["normalize", "getOptions"]);
    const options = T.getOptions();
    assert.deepEqual(options.map(option => option.value), [
        "crossfade", "fade", "zoom", "wipe-left", "wipe-right", "wipe-up", "wipe-down"
    ]);
    for (const option of options) {
        assert.ok(typeof option.label === "string" && option.label.length > 0, `${option.value}: missing label`);
        assert.equal(T.normalize(option.value), option.value, `${option.value}: option must be canonical`);
    }

    for (const [input, expected] of [
        ["FadeColour", "fade"],
        ["ZoomBlurPull", "zoom"],
        ["Wipe", "wipe-left"],
        ["wipe right", "wipe-right"],
        ["wipe_up", "wipe-up"],
        ["WipeDown", "wipe-down"],
        ["unknown-transition", "crossfade"],
        ["", "crossfade"],
        [undefined, "crossfade"],
        [null, "crossfade"]
    ]) {
        assert.equal(T.normalize(input), expected, `normalize(${String(input)})`);
    }
});

test("wallpaper rendering copy documents both gates, awww/legacy fallback, global wallpaper and fallback transition", () => {
    const combined = backgroundSource();
    assert.match(combined, /both the background layer/i, "must explain background.enabled + wallpaperEnabled gate");
    assert.match(combined, /requires the background layer/i, "toggle must note dependency on background.enabled");
    assert.match(combined, /disabling either falls back to awww/i, "must document either gate disabling falls back to awww");
    assert.match(combined, /still images/i, "must mention still-image awww fallback");
    assert.match(combined, /legacy video window/i, "must mention legacy video window fallback");
    assert.match(combined, /video\s*(?:and|\/)\s*GIF/i, "must mention video/GIF fallback");
    assert.match(combined, /stays global/i, "must note wallpaper selection remains global");
    assert.match(combined, /appearance\.wallpaper/, "must name global appearance.wallpaper");
    assert.match(combined, /Unsupported transition names/i, "must explain unsupported transition names");
    assert.match(combined, /fall back to Crossfade/i, "must explain unsupported transition fallback to Crossfade");

    // Existing backdrop blur limitation note stays intact.
    const page = read(pageRel);
    assert.match(page, /Backdrop blur/i);
    assert.match(page, /not supported/i);
});

test("resetPage only runs globally and restores wallpaper rendering defaults", () => {
    const page = read(pageRel);
    const resetBody = functionBody(page, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");

    const defaults = loadLibrary(defaultsRel);
    assert.equal(defaults.background.wallpaperEnabled, true);
    assert.equal(defaults.background.wallpaperTransition, "crossfade");

    for (const key of ["background.enabled", "background.wallpaperEnabled", "background.wallpaperTransition"]) {
        assert.match(
            resetBody,
            new RegExp(`Config\\.${escapeRegex(key)}\\s*=\\s*Defaults\\.${escapeRegex(key)}\\s*;`),
            `resetPage missing ${key}`
        );
    }
});

test("scoped background controls use SettingsScope.config with SettingRow reset and shared monitor reset", () => {
    const scope = read(scopeRel);
    const configProperty = /^[ \t]*readonly\s+property\s+var\s+config\s*:\s*(.+)$/m.exec(scope);
    assert.ok(configProperty, "SettingsScope missing config property");
    assert.match(
        configProperty[1],
        /root\.isScreen\s*\?\s*Config\.forScreen\(root\.screen\)\s*:\s*Config\b/,
        "SettingsScope.config must be global Config in Global scope and Config.forScreen(screen) in monitor scope"
    );

    const resetOverride = functionBody(scope, "function resetOverride(kind: string, path: string): void");
    assert.match(resetOverride, /Config\.resetScreenOption\(root\.screen,\s*path\)/);
    const resetMonitor = functionBody(scope, "function resetMonitor(): void");
    assert.match(resetMonitor, /if \(!root\.isScreen\)\s*return;/);
    assert.match(resetMonitor, /Config\.resetScreen\(root\.screen\)/);

    const row = read(rowRel);
    assert.match(row, /property\s+string\s+scopePath\s*:\s*""/);
    assert.match(row, /SettingsScope\.isOverridden\(root\.scopeKind,\s*root\.scopePath\)/);
    assert.match(row, /ScopeOverrideBadge\s*\{/);
    assert.match(row, /scopeKind:\s*root\.scopeKind/);
    assert.match(row, /scopePath:\s*root\.scopePath/);

    const badge = read(badgeRel);
    assert.match(badge, /SettingsScope\.resetOverride\(root\.scopeKind,\s*root\.scopePath\)/);

    const content = read(contentRel);
    assert.match(content, /onResetMonitorRequested:[\s\S]*?SettingsScope\.resetMonitor\(\)/);
    const header = read(headerRel);
    assert.match(header, /visible:\s*root\.canReset\s*&&\s*!SettingsScope\.isScreen/);

    const combined = backgroundSource();
    assert.doesNotMatch(combined, /resetMonitor\s*\(/, "page must rely on shared header monitor reset");
    assert.doesNotMatch(combined, /resetOverride\s*\(/, "rows must rely on SettingRow override badges");

    // The background wallpaper keys are per-monitor (not global-only), while the
    // selected wallpaper path itself remains global.
    const ScreenConfig = loadQmlLibrary(path.join(root, screenConfigRel), ["isGlobalOnly"]);
    for (const key of ["background.enabled", "background.wallpaperEnabled", "background.wallpaperTransition"])
        assert.equal(ScreenConfig.isGlobalOnly(key), false, `${key} must stay per-monitor`);
    assert.equal(ScreenConfig.isGlobalOnly("appearance.wallpaper"), true, "appearance.wallpaper must stay global");
});

test("catalog and search advertise global and per-monitor wallpaper controls", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);

    const ids = catalog.map(page => page.id);
    assert.equal(new Set(ids).size, ids.length, "catalog has duplicate page ids");
    const background = catalog.find(page => page.id === "background");
    assert.ok(background, "catalog missing background page");
    assert.equal(background.perScreen, true);
    assert.equal(background.section, "Appearance");
    assert.equal(background.implemented, true);
    assert.notEqual(background.resettable, false);
    assert.ok(ids.indexOf("background") > ids.indexOf("wallpaper"), "background must stay after wallpaper");
    assert.ok(ids.indexOf("background") < ids.indexOf("animations"), "background must stay before animations");
    assert.match(background.subtitle, /in-shell/i);
    assert.match(background.subtitle, /transition/i);
    assert.match(background.subtitle, /per-monitor/i);
    for (const term of [
        "in-shell", "wallpaper", "transition", "per-monitor", "crossfade", "fade", "zoom",
        "wipe-left", "wipe-right", "wipe-up", "wipe-down", "awww", "fallback", "appearance.wallpaper"
    ])
        assert.ok(background.keywords.toLowerCase().includes(term), `background keywords missing ${term}`);

    const wallpaper = catalog.find(page => page.id === "wallpaper");
    assert.ok(wallpaper, "catalog missing wallpaper page");
    assert.equal(wallpaper.perScreen, false);
    assert.ok(ids.indexOf("wallpaper") < ids.indexOf("background"), "wallpaper stays before background");
    assert.match(wallpaper.subtitle, /in-shell/i);
    assert.match(wallpaper.subtitle, /transition/i);
    for (const term of ["in-shell", "engine", "transition", "crossfade", "fade", "zoom", "wipe", "fallback"])
        assert.ok(wallpaper.keywords.toLowerCase().includes(term), `wallpaper keywords missing ${term}`);

    // Main's global entries stay under wallpaper; per-monitor rows are indexed under background.
    const wallpaperEntries = search.entries.filter(entry => entry.page === "wallpaper");
    assert.ok(wallpaperEntries.some(entry => entry.title === "In-shell wallpaper"), "missing global In-shell wallpaper search entry");
    assert.ok(wallpaperEntries.some(entry => entry.title === "Wallpaper transition"), "missing global Wallpaper transition search entry");

    const backgroundEntries = search.entries.filter(entry => entry.page === "background");
    assert.ok(backgroundEntries.some(entry => /in-shell wallpaper/i.test(entry.title)), "missing scoped In-shell wallpaper search entry");
    assert.ok(backgroundEntries.some(entry => /wallpaper transition/i.test(entry.title)), "missing scoped Wallpaper transition search entry");
    assert.ok(backgroundEntries.some(entry => /crossfade/i.test(entry.keywords) && /awww/i.test(entry.keywords)),
        "scoped wallpaper search entry should cover transition and awww fallback terms");

    const bothQueries = [
        "in-shell wallpaper", "wallpaper transition", "crossfade", "fade", "zoom", "wipe", "awww fallback"
    ];
    for (const query of bothQueries) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "wallpaper"), `search '${query}' missing wallpaper result`);
        assert.ok(results.some(entry => entry.page === "background"), `search '${query}' missing background result`);
    }
    for (const query of ["background layer", "per-monitor background", "wallpaper rendering", "in-shell engine"]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "background"), `search '${query}' missing background result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);

    const loader = read(loaderRel);
    const match = /case\s+"background":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing background case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*BackgroundPage\\s*\\{\\s*\\}`),
        "background loader case must map to BackgroundPage"
    );
});
