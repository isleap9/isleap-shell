import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const screenConfigRel = "quickshell/config/ScreenConfig.js";
const pageRel = "quickshell/modules/settings/pages/BarPage.qml";
const cardsDir = "quickshell/modules/settings/pages/bar";
const layoutRel = `${cardsDir}/BarLayoutCard.qml`;
const previewRel = "quickshell/modules/settings/BarEdgePreview.qml";
const behaviourRel = `${cardsDir}/BarBehaviourCard.qml`;
const modulesRel = `${cardsDir}/BarModulesCard.qml`;
const workspacesRel = `${cardsDir}/BarWorkspacesCard.qml`;
const activeWindowRel = `${cardsDir}/BarActiveWindowCard.qml`;
const trayRel = `${cardsDir}/BarTrayCard.qml`;
const popoutsRel = `${cardsDir}/BarPopoutsCard.qml`;
const clockRel = `${cardsDir}/BarClockCard.qml`;
const statusRel = `${cardsDir}/BarStatusCard.qml`;
const scrollRel = `${cardsDir}/BarScrollCard.qml`;
const cardRels = [
    layoutRel,
    behaviourRel,
    modulesRel,
    workspacesRel,
    activeWindowRel,
    trayRel,
    popoutsRel,
    clockRel,
    statusRel,
    scrollRel
];
const allRels = [pageRel, ...cardRels];

const directScopePaths = [
    "bar.thickness",
    "appearance.frameThickness",
    "appearance.frameRadius",
    "bar.autoHide",
    "bar.showOnHover",
    "bar.dragThreshold",
    "bar.modules",
    "bar.workspaceStyle",
    "bar.workspaceCount",
    "bar.workspaces.activeIndicator",
    "bar.workspaces.activeTrail",
    "bar.workspaces.occupiedBg",
    "bar.workspaces.showUnoccupied",
    "bar.workspaces.perMonitor",
    "bar.workspaces.showWindows",
    "bar.workspaces.showWindowsOnSpecialWorkspaces",
    "bar.workspaces.maxWindowIcons",
    "bar.activeWindow.showTitle",
    "bar.activeWindow.showOnHover",
    "bar.activeWindow.compact",
    "bar.activeWindow.inverted",
    "bar.tray.background",
    "bar.tray.recolour",
    "bar.tray.compact",
    "bar.popouts.activeWindow",
    "bar.popouts.tray",
    "bar.popouts.statusIcons",
    "bar.clockFormat",
    "bar.showDate",
    "bar.clock.showSeconds",
    "bar.clock.showIcon",
    "bar.clock.background",
    "bar.statusIcons",
    "bar.scrollActions.workspaces",
    "bar.scrollActions.volume",
    "bar.scrollActions.brightness"
];

const scopedConfigPaths = [
    "appearance.frameThickness",
    "appearance.frameRadius",
    "bar.edge",
    "bar.thickness",
    "bar.autoHide",
    "bar.showOnHover",
    "bar.dragThreshold",
    "bar.modules",
    "bar.disabled",
    "bar.workspaceStyle",
    "bar.workspaceCount",
    "bar.clockFormat",
    "bar.showDate",
    "bar.popouts.activeWindow",
    "bar.popouts.tray",
    "bar.popouts.statusIcons",
    "bar.workspaces.activeIndicator",
    "bar.workspaces.activeTrail",
    "bar.workspaces.occupiedBg",
    "bar.workspaces.showUnoccupied",
    "bar.workspaces.perMonitor",
    "bar.workspaces.showWindows",
    "bar.workspaces.maxWindowIcons",
    "bar.workspaces.showWindowsOnSpecialWorkspaces",
    "bar.activeWindow.showTitle",
    "bar.activeWindow.showOnHover",
    "bar.activeWindow.compact",
    "bar.activeWindow.inverted",
    "bar.tray.background",
    "bar.tray.recolour",
    "bar.tray.compact",
    "bar.clock.background",
    "bar.clock.showIcon",
    "bar.clock.showSeconds",
    "bar.statusIcons",
    "bar.statusDisabled",
    "bar.scrollActions.workspaces",
    "bar.scrollActions.volume",
    "bar.scrollActions.brightness"
];

const cardImports = [
    "QtQuick",
    "QtQuick\\.Layouts",
    "qs\\.components",
    "qs\\.config",
    "qs\\.services",
    "qs\\.modules\\.settings"
];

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

function findComponentBlock(src, type, pattern, label) {
    const finder = new RegExp(`\\b${type}\\s*\\{`, "g");
    let match;
    while ((match = finder.exec(src))) {
        const body = blockAfter(src, match.index);
        if (pattern.test(body))
            return body;
    }
    assert.fail(`missing ${type} block for ${label}`);
}

function assertSliderRange(row, scopePath, min, max, step) {
    assert.match(row, /SettingsSlider\s*\{/, `${scopePath}: missing SettingsSlider`);
    const slider = blockAfter(row, row.indexOf("SettingsSlider"));
    assert.match(slider, new RegExp(`minimum:\\s*${escapeRegex(String(min))}\\b`), `${scopePath}: minimum should be ${min}`);
    assert.match(slider, new RegExp(`maximum:\\s*${escapeRegex(String(max))}\\b`), `${scopePath}: maximum should be ${max}`);
    assert.match(slider, new RegExp(`step:\\s*${escapeRegex(String(step))}\\b`), `${scopePath}: step should be ${step}`);
}

function assertCardImports(src, rel) {
    for (const imp of cardImports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/, `${rel}: should declare Card markup`);
}

function assertScopedSwitch(src, scopePath, target, options = {}) {
    const row = rowBlock(src, scopePath);
    assert.match(row, /label:\s*"[^"]+"/, `${scopePath}: missing label`);
    assert.match(row, /description:\s*"[^"]+"/, `${scopePath}: missing description`);
    if (options.label)
        assert.match(row, new RegExp(`label:\\s*"${escapeRegex(options.label)}"`), `${scopePath}: wrong label`);
    findComponentBlock(row, "M3Switch", new RegExp(`checked:\\s*${escapeRegex(target)}\\b`), scopePath);
    assert.match(
        row,
        new RegExp(`onToggled:\\s*checked\\s*=>\\s*${escapeRegex(target)}\\s*=\\s*checked\\b`),
        `${scopePath}: switch must write ${target}`
    );
    assert.doesNotMatch(row, /\bConfig\./, `${scopePath}: must not bind global Config`);
    if (options.pattern)
        assert.match(row, options.pattern, `${scopePath}: description should mention expected behaviour`);
    return row;
}

function assertScopedSlider(src, scopePath, target, min, max, step, options = {}) {
    const row = rowBlock(src, scopePath);
    assert.match(row, /description:\s*"[^"]+"/, `${scopePath}: missing description`);
    if (options.label)
        assert.match(row, new RegExp(`label:\\s*"${escapeRegex(options.label)}"`), `${scopePath}: wrong label`);
    assertSliderRange(row, scopePath, min, max, step);
    const slider = blockAfter(row, row.indexOf("SettingsSlider"));
    assert.match(slider, new RegExp(`value:\\s*${escapeRegex(target)}\\b`), `${scopePath}: slider value must bind ${target}`);
    if (options.suffix)
        assert.match(slider, new RegExp(`suffix:\\s*"${escapeRegex(options.suffix)}"`), `${scopePath}: missing suffix`);
    assert.match(
        row,
        new RegExp(`onMoved:\\s*value\\s*=>\\s*${escapeRegex(target)}\\s*=\\s*Math\\.round\\(value\\)`),
        `${scopePath}: slider must write rounded ${target}`
    );
    assert.doesNotMatch(row, /\bConfig\./, `${scopePath}: must not bind global Config`);
    return row;
}

function getPath(obj, dotted) {
    let current = obj;
    for (const part of dotted.split(".")) {
        if (current === null || typeof current !== "object" || !(part in current))
            return undefined;
        current = current[part];
    }
    return current;
}

function leafPaths(obj, prefix = "") {
    const out = [];
    if (Array.isArray(obj) || obj === null || typeof obj !== "object") {
        out.push(prefix);
        return out;
    }
    for (const key of Object.keys(obj))
        out.push(...leafPaths(obj[key], prefix.length === 0 ? key : `${prefix}.${key}`));
    return out;
}

test("catalog registers bar as a per-screen Shell page with frame radius, popouts and scope metadata", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);
    const page = catalog.find(entry => entry.id === "bar");

    assert.ok(page, "catalog missing bar page");
    assert.equal(page.perScreen, true);
    assert.equal(page.section, "Shell");
    assert.equal(page.implemented, true);
    assert.notEqual(page.resettable, false);
    assert.ok(ids.indexOf("bar") > ids.indexOf("tokens"), "bar must come after tokens");
    assert.ok(ids.indexOf("bar") < ids.indexOf("monitors"), "bar must come before monitors");

    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof page[field] === "string" && page[field].length > 0, `bar: ${field} must not be empty`);
    assert.match(page.subtitle, /per-monitor|per monitor/i);
    assert.match(page.subtitle, /frame/i);
    assert.match(page.subtitle, /popout/i);
    for (const pattern of [
        /edge/i,
        /frame thickness|frameThickness/i,
        /frame radius|frameRadius/i,
        /popout/i,
        /special workspace/i,
        /per monitor|per-monitor/i
    ]) {
        assert.match(page.keywords, pattern);
    }
});

test("loader maps bar to BarPage and search indexes existing and new controls", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);
    const loader = read(loaderRel);

    const match = /case\s+"bar":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing bar case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*BarPage\\s*\\{\\s*\\}`),
        "bar loader case must map to BarPage"
    );

    const entries = search.entries.filter(entry => entry.page === "bar");
    assert.ok(entries.length >= 36, `expected existing and new bar search entries, found ${entries.length}`);
    for (const [label, pattern] of [
        ["bar edge", /bar edge|left, top, right or bottom/i],
        ["bar thickness", /bar thickness|thickness width/i],
        ["frame thickness", /frame thickness/i],
        ["frame radius", /frame radius|corner radius/i],
        ["persistent", /persistent/i],
        ["show on hover", /show on hover/i],
        ["drag threshold", /drag threshold/i],
        ["modules", /modules/i],
        ["workspace style", /workspace style/i],
        ["workspace count", /workspace count/i],
        ["active indicator", /active indicator/i],
        ["active trail", /active trail/i],
        ["occupied background", /occupied background/i],
        ["show unoccupied", /unoccupied/i],
        ["per monitor workspaces", /per monitor/i],
        ["workspace window icons", /window/i],
        ["max window icons", /max window icons/i],
        ["active window title", /active window title/i],
        ["active window compact", /active window compact/i],
        ["active window inverted", /active window inverted/i],
        ["tray background", /tray background/i],
        ["tray recolour", /tray recolour/i],
        ["tray compact", /tray compact/i],
        ["clock format", /clock format/i],
        ["show date", /show date/i],
        ["clock seconds", /clock seconds/i],
        ["clock icon", /clock icon/i],
        ["clock background", /clock background/i],
        ["status icons", /status icons/i],
        ["scroll actions", /scroll actions/i],
        ["scope", /scope|per monitor|per-monitor/i],
        ["active window popout", /active window popout/i],
        ["tray popout", /tray popout|tray menu/i],
        ["status popout", /status.*popout/i],
        ["special workspace windows", /special workspace/i],
        ["per-monitor keywords on new entries", /per monitor|per-monitor/i]
    ]) {
        assert.ok(
            entries.some(entry => pattern.test(entry.title + " " + entry.description + " " + entry.keywords)),
            `no bar search entry covers ${label}`
        );
    }

    for (const query of [
        "bar", "frame radius", "frame thickness", "bar scope", "popout",
        "active window popout", "tray popout", "status popout",
        "show windows on special workspaces", "special workspace", "per monitor"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "bar"), `search '${query}' has no bar result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("bar defaults and scope classification cover every live key", () => {
    const defaults = loadLibrary(defaultsRel);
    const screenConfig = loadLibrary(screenConfigRel);
    const bar = defaults.bar;

    assert.equal(bar.edge, "left");
    assert.equal(bar.thickness, 64);
    assert.equal(bar.autoHide, false);
    assert.equal(bar.showOnHover, true);
    assert.equal(bar.dragThreshold, 20);
    assert.equal(bar.workspaceStyle, "shapes");
    assert.equal(bar.workspaceCount, 5);
    assert.equal(bar.clockFormat, "24h");
    assert.equal(bar.showDate, false);
    assert.equal(bar.popouts.activeWindow, true);
    assert.equal(bar.popouts.tray, true);
    assert.equal(bar.popouts.statusIcons, true);
    assert.equal(bar.workspaces.showWindowsOnSpecialWorkspaces, true);
    assert.equal(bar.workspaces.maxWindowIcons, 3);
    assert.equal(defaults.appearance.frameThickness, 12);
    assert.equal(defaults.appearance.frameRadius, 28);

    for (const key of leafPaths(bar))
        assert.notStrictEqual(getPath(bar, key), undefined, `Defaults.bar missing ${key}`);

    const defaultLeaves = leafPaths(bar).map(key => `bar.${key}`);
    for (const pathName of scopedConfigPaths) {
        assert.ok(
            defaultLeaves.includes(pathName)
                || pathName === "appearance.frameThickness"
                || pathName === "appearance.frameRadius",
            `${pathName} must exist in Defaults.bar or appearance defaults`
        );
        assert.equal(screenConfig.isGlobalOnly(pathName), false, `${pathName} must be per-monitor`);
        assert.equal(screenConfig.isObjectPath(pathName), false, `${pathName} must be a leaf path`);
    }
    for (const advancedKey of [
        "bar.workspaces.displayType",
        "bar.workspaces.specialDisplayType",
        "bar.workspaces.label",
        "bar.workspaces.occupiedLabel",
        "bar.workspaces.activeLabel",
        "bar.workspaces.capitalisation",
        "bar.workspaces.workspaceIcons",
        "bar.workspaces.specialWorkspaceIcons",
        "bar.workspaces.windowIcons",
        "bar.workspaces.ignoredTags",
        "bar.tray.iconSubs",
        "bar.tray.hiddenIcons"
    ]) {
        assert.ok(defaultLeaves.includes(advancedKey), `Defaults.bar missing ${advancedKey} for Task 18/reset`);
    }

    for (const pathName of [
        "bar.workspaces.workspaceIcons",
        "bar.workspaces.specialWorkspaceIcons",
        "bar.workspaces.ignoredTags",
        "bar.workspaces.windowIcons",
        "bar.tray.iconSubs",
        "bar.tray.hiddenIcons"
    ]) {
        assert.equal(screenConfig.isGlobalOnly(pathName), true, `${pathName} stays global-only until Task 18`);
    }
});

test("ScreenConfig proxy writes scoped bar and frame keys as sparse overlays and ignores global-only keys", () => {
    const S = loadQmlLibrary(path.join(root, screenConfigRel), ["makeRoot"]);
    const globalRoot = {
        appearance: { frameThickness: 12, frameRadius: 28 },
        bar: {
            edge: "left",
            thickness: 64,
            autoHide: false,
            showOnHover: true,
            dragThreshold: 20,
            modules: ["launcher", "workspaces"],
            disabled: [],
            workspaceStyle: "shapes",
            workspaceCount: 5,
            clockFormat: "24h",
            showDate: false,
            popouts: { activeWindow: true, tray: true, statusIcons: true },
            workspaces: {
                activeIndicator: true,
                activeTrail: true,
                occupiedBg: false,
                showUnoccupied: true,
                perMonitor: true,
                showWindows: true,
                maxWindowIcons: 3,
                showWindowsOnSpecialWorkspaces: true,
                workspaceIcons: [],
                specialWorkspaceIcons: [],
                windowIcons: [],
                ignoredTags: []
            },
            activeWindow: { showTitle: true, showOnHover: false, compact: false, inverted: false },
            tray: { background: true, recolour: false, compact: false, iconSubs: [], hiddenIcons: [] },
            clock: { background: false, showIcon: true, showSeconds: false },
            statusIcons: ["lockStatus", "network"],
            statusDisabled: [],
            scrollActions: { workspaces: true, volume: true, brightness: true }
        }
    };
    const layer = {
        overrides: {},
        loadError: "",
        writeOverrides(next) {
            this.written = next;
            this.overrides = next;
        }
    };
    const cfg = S.makeRoot(globalRoot, layer);

    cfg.bar.edge = "top";
    cfg.bar.thickness = 72;
    cfg.appearance.frameThickness = 16;
    cfg.appearance.frameRadius = 40;
    cfg.bar.popouts.tray = false;
    cfg.bar.workspaces.showWindowsOnSpecialWorkspaces = false;
    cfg.bar.modules = ["launcher", "power"];
    cfg.bar.disabled = ["status"];
    cfg.bar.statusIcons = ["network", "audio"];
    cfg.bar.statusDisabled = ["kbLayout"];

    assert.deepEqual(layer.written, {
        appearance: { frameThickness: 16, frameRadius: 40 },
        bar: {
            edge: "top",
            thickness: 72,
            popouts: { tray: false },
            workspaces: { showWindowsOnSpecialWorkspaces: false },
            modules: ["launcher", "power"],
            disabled: ["status"],
            statusIcons: ["network", "audio"],
            statusDisabled: ["kbLayout"]
        }
    });
    assert.equal(cfg.bar.edge, "top");
    assert.equal(cfg.appearance.frameRadius, 40);
    assert.equal(cfg.bar.popouts.tray, false);
    assert.equal(cfg.bar.workspaces.showWindowsOnSpecialWorkspaces, false);
    assert.equal(globalRoot.bar.edge, "left", "global root must stay untouched by scoped writes");
    assert.equal(globalRoot.appearance.frameRadius, 28, "global appearance must stay untouched");
    assert.deepEqual(globalRoot.bar.modules, ["launcher", "workspaces"]);

    const beforeGlobalOnly = JSON.stringify(layer.written);
    cfg.bar.workspaces.workspaceIcons = [{ name: "x", regex: "x", flags: "", icon: "x" }];
    cfg.bar.workspaces.specialWorkspaceIcons = [{ name: "y", regex: "y", flags: "", icon: "y" }];
    cfg.bar.workspaces.windowIcons = [{ name: "z", regex: "z", flags: "", icon: "z" }];
    cfg.bar.workspaces.ignoredTags = ["tag"];
    cfg.bar.tray.iconSubs = [{ id: "x", icon: "y" }];
    cfg.bar.tray.hiddenIcons = ["x"];
    assert.equal(JSON.stringify(layer.written), beforeGlobalOnly, "global-only writes must be ignored in monitor scope");

    cfg.bar.modules = ["clock"];
    assert.deepEqual(layer.written.bar.modules, ["clock"]);
    cfg.bar.modules = ["power"];
    assert.deepEqual(layer.written.bar.modules, ["power"], "list writes replace entries rather than mutating shared arrays");
});

test("BarPage mounts the ten cards in order and resets all bar and frame defaults atomically", () => {
    assert.ok(fs.existsSync(path.join(root, pageRel)), `${pageRel} should exist`);
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${pageRel}: missing ${imp} import`);
    assert.match(src, /^import "bar"\s*$/m);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.doesNotMatch(src, /\bCard\s*\{/, "BarPage should mount cards rather than define them");
    assert.doesNotMatch(src, /\bSettingRow\s*\{/, "BarPage should not keep inline rows");

    const order = [
        "BarLayoutCard",
        "BarBehaviourCard",
        "BarModulesCard",
        "BarWorkspacesCard",
        "BarActiveWindowCard",
        "BarTrayCard",
        "BarPopoutsCard",
        "BarClockCard",
        "BarStatusCard",
        "BarScrollCard"
    ];
    for (const card of order)
        assert.match(src, new RegExp(`\\b${card}\\s*\\{[^}]*Layout\\.fillWidth:\\s*true`, "m"), `missing ${card}`);
    for (let i = 1; i < order.length; i++)
        assert.ok(src.indexOf(order[i - 1]) < src.indexOf(order[i]), `${order[i - 1]} must precede ${order[i]}`);

    const resetBody = functionBody(src, "function resetPage(): void");
    const outsideReset = src.replace(resetBody, "");
    assert.doesNotMatch(outsideReset, /Config\.(?:bar|appearance)\./, "only resetPage may bind global bar/appearance Config");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.doesNotMatch(resetBody, /Config\.bar\s*=/);
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.bar\s*\)\s*\)/, "resetPage must deep-clone bar defaults");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/, "resetPage must complete synchronously");
    assert.doesNotMatch(src, /\bTimer\s*\{/, "BarPage must not own a reset Timer");

    const batchBody = blockAfter(resetBody, resetBody.indexOf("Config.batchUpdate("));
    assert.equal(
        (resetBody.match(/Config\.bar\./g) || []).length,
        (batchBody.match(/Config\.bar\./g) || []).length,
        "all bar resets must happen inside Config.batchUpdate"
    );
    assert.equal(
        (resetBody.match(/Config\.appearance\./g) || []).length,
        (batchBody.match(/Config\.appearance\./g) || []).length,
        "all frame size resets must happen inside Config.batchUpdate"
    );

    const defaults = loadLibrary(defaultsRel);
    const barLeafKeys = leafPaths(defaults.bar);
    assert.ok(barLeafKeys.includes("popouts.tray"));
    assert.ok(barLeafKeys.includes("workspaces.showWindowsOnSpecialWorkspaces"));
    assert.ok(barLeafKeys.includes("workspaces.workspaceIcons"));
    assert.ok(barLeafKeys.includes("tray.iconSubs"));

    for (const key of barLeafKeys) {
        const escaped = key.split(".").map(escapeRegex).join("\\.");
        const value = getPath(defaults.bar, key);
        if (Array.isArray(value)) {
            assert.match(
                batchBody,
                new RegExp(`Config\\.bar\\.${escaped}\\s*=\\s*defaults\\.${escaped}\\.slice\\(\\)\\s*;`),
                `resetPage must restore a fresh array for bar.${key}`
            );
        } else {
            assert.match(
                batchBody,
                new RegExp(`Config\\.bar\\.${escaped}\\s*=\\s*defaults\\.${escaped}\\s*;`),
                `resetPage missing bar.${key}`
            );
        }
    }
    assert.match(batchBody, /Config\.appearance\.frameThickness\s*=\s*Defaults\.appearance\.frameThickness\s*;/);
    assert.match(batchBody, /Config\.appearance\.frameRadius\s*=\s*Defaults\.appearance\.frameRadius\s*;/);
});

test("BarLayoutCard keeps the edge preview and scopes bar thickness, frame thickness and new frame radius", () => {
    assert.ok(fs.existsSync(path.join(root, layoutRel)), `${layoutRel} should exist`);
    const src = read(layoutRel);
    assert.ok(lineCount(src) <= 300, `${layoutRel}: ${lineCount(src)} lines`);
    assertCardImports(src, layoutRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Bar edge"/);
    assert.match(src, /title:\s*"Bar & frame"/);

    const preview = findComponentBlock(src, "BarEdgePreview", /edge:\s*cfg\.bar\.edge\b/, "bar edge preview");
    assert.match(preview, /onEdgePicked:\s*edge\s*=>\s*cfg\.bar\.edge\s*=\s*edge/);

    const segmented = findComponentBlock(src, "Segmented", /value:\s*cfg\.bar\.edge\b/, "bar edge segmented");
    assert.match(segmented, /onSelected:\s*value\s*=>\s*cfg\.bar\.edge\s*=\s*value/);
    for (const [value, label] of [["left", "Left"], ["top", "Top"], ["right", "Right"], ["bottom", "Bottom"]])
        assert.match(segmented, new RegExp(`value:\\s*"${value}"[^}]*label:\\s*"${label}"`));

    const edgeBadge = findComponentBlock(src, "ScopeOverrideBadge", /scopePath:\s*"bar\.edge"/, "bar edge override badge");
    assert.match(edgeBadge, /scopePath:\s*"bar\.edge"/);

    assertScopedSlider(src, "bar.thickness", "cfg.bar.thickness", 44, 96, 2, {
        label: "Bar thickness",
        suffix: " px"
    });
    assertScopedSlider(src, "appearance.frameThickness", "cfg.appearance.frameThickness", 4, 24, 1, {
        label: "Frame thickness",
        suffix: " px"
    });
    const radiusRow = assertScopedSlider(src, "appearance.frameRadius", "cfg.appearance.frameRadius", 12, 64, 1, {
        label: "Frame radius",
        suffix: " px"
    });
    assert.match(radiusRow, /corner radius|rounding/i);
    assert.doesNotMatch(src, /\bConfig\./);
});

test("BarEdgePreview renders the active scope config and matching preview screen", () => {
    assert.ok(fs.existsSync(path.join(root, previewRel)), `${previewRel} should exist`);
    const src = read(previewRel);
    assert.ok(lineCount(src) <= 300, `${previewRel}: ${lineCount(src)} lines`);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /SettingsScope\.screen/);
    assert.match(src, /Quickshell\.screens/);
    assert.match(src, /Number\(cfg\.bar\.thickness\)\s*\*\s*root\.stageScale/);
    assert.match(src, /Number\(cfg\.appearance\.frameThickness\)\s*\*\s*root\.stageScale/);
    assert.match(src, /Number\(cfg\.appearance\.frameRadius\)\s*\*\s*root\.stageScale/);
    const bar = blockAfter(src, src.indexOf("Bar {"));
    assert.match(bar, /screen:\s*root\.previewScreen\b/);
    assert.match(bar, /thickness:\s*Number\(root\.cfg\.bar\.thickness\)/);
    assert.match(src, /return screens\.length\s*>\s*0\s*\?\s*screens\[0\]\s*:\s*null/, "Global/missing screen falls back to first screen");
    assert.doesNotMatch(src, /\bConfig\./, "preview must resolve values through SettingsScope.config");
});

test("BarBehaviourCard scopes persistent, show on hover and drag threshold with enabled states", () => {
    assert.ok(fs.existsSync(path.join(root, behaviourRel)), `${behaviourRel} should exist`);
    const src = read(behaviourRel);
    assert.ok(lineCount(src) <= 300, `${behaviourRel}: ${lineCount(src)} lines`);
    assertCardImports(src, behaviourRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Behaviour"/);

    const persistent = rowBlock(src, "bar.autoHide");
    assert.match(persistent, /label:\s*"Persistent"/);
    findComponentBlock(persistent, "M3Switch", /checked:\s*!cfg\.bar\.autoHide\b/, "persistent switch");
    assert.match(persistent, /onToggled:\s*checked\s*=>\s*cfg\.bar\.autoHide\s*=\s*!checked/);
    assert.doesNotMatch(persistent, /\bConfig\./);

    const hoverRow = assertScopedSwitch(src, "bar.showOnHover", "cfg.bar.showOnHover", { label: "Show on hover" });
    assert.match(hoverRow, /enabled:\s*cfg\.bar\.autoHide\b/);

    const dragRow = assertScopedSlider(src, "bar.dragThreshold", "cfg.bar.dragThreshold", 0, 100, 5, {
        label: "Drag threshold",
        suffix: " px"
    });
    assert.match(dragRow, /enabled:\s*cfg\.bar\.autoHide\b/);
    assert.doesNotMatch(src, /\bConfig\./);
});

test("BarModulesCard preserves module metadata and reorder logic using fresh scoped arrays", () => {
    assert.ok(fs.existsSync(path.join(root, modulesRel)), `${modulesRel} should exist`);
    const src = read(modulesRel);
    assert.ok(lineCount(src) <= 300, `${modulesRel}: ${lineCount(src)} lines`);
    assertCardImports(src, modulesRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /^import "\.\.\/\.\.\/SettingsEditors\.js" as Editors\s*$/m);
    assert.match(src, /title:\s*"Modules"/);

    for (const name of ["logo", "launcher", "workspaces", "activeWindow", "spacer", "tray", "status", "clock", "power"]) {
        assert.match(src, new RegExp(`"${name}"`), `knownModules missing ${name}`);
        assert.match(src, new RegExp(`\\b${name}:\\s*\\{\\s*label:`), `moduleMeta missing ${name}`);
    }

    const disabledBadge = findComponentBlock(src, "ScopeOverrideBadge", /scopePath:\s*"bar\.disabled"/, "bar disabled override badge");
    assert.match(disabledBadge, /scopePath:\s*"bar\.disabled"/);

    const row = rowBlock(src, "bar.modules");
    assert.match(src, /Repeater\s*\{[\s\S]*?model:\s*root\.moduleOrder/, "modules must iterate moduleOrder");
    findComponentBlock(row, "M3Switch", /checked:\s*root\.isModuleEnabled\(moduleRow\.modelData\)/, "module switch");
    assert.match(row, /onToggled:\s*checked\s*=>\s*root\.setModuleEnabled\(moduleRow\.modelData,\s*checked\)/);
    const upButton = findComponentBlock(row, "IconButton", /icon:\s*"arrow_upward"/, "module up button");
    assert.match(upButton, /onClicked:\s*root\.moveModule\(moduleRow\.index,\s*-1\)/);
    const downButton = findComponentBlock(row, "IconButton", /icon:\s*"arrow_downward"/, "module down button");
    assert.match(downButton, /onClicked:\s*root\.moveModule\(moduleRow\.index,\s*1\)/);
    assert.doesNotMatch(row, /\bConfig\./);

    const moduleListBody = functionBody(src, "function moduleList(");
    assert.match(moduleListBody, /Editors\.asArray\(value\)/);
    assert.match(moduleListBody, /filter\(/);

    const buildBody = functionBody(src, "function buildModuleOrder(");
    assert.match(buildBody, /root\.moduleList\(cfg\.bar\.modules\)/);
    assert.match(buildBody, /root\.knownModules\.includes\(name\)/);
    assert.match(buildBody, /name === "tray"/);
    assert.doesNotMatch(buildBody, /\bConfig\./);

    const isEnabledBody = functionBody(src, "function isModuleEnabled(");
    assert.match(isEnabledBody, /root\.moduleList\(cfg\.bar\.disabled\)/);
    assert.match(isEnabledBody, /root\.moduleList\(cfg\.bar\.modules\)/);
    assert.match(isEnabledBody, /return name === "tray"/);
    assert.doesNotMatch(isEnabledBody, /\bConfig\./);

    const setEnabledBody = functionBody(src, "function setModuleEnabled(");
    assert.match(setEnabledBody, /root\.moduleList\(cfg\.bar\.disabled\)/);
    assert.match(setEnabledBody, /root\.moduleList\(cfg\.bar\.modules\)/);
    assert.match(setEnabledBody, /const disabledChanged\s*=/);
    assert.match(setEnabledBody, /if\s*\(!disabledChanged\s*&&\s*nextModules\s*===\s*null\)\s*return;/);
    assert.match(setEnabledBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/);
    assert.match(setEnabledBody, /cfg\.bar\.disabled\s*=\s*nextDisabled\s*;/);
    assert.match(setEnabledBody, /cfg\.bar\.modules\s*=\s*nextModules\s*;/);
    assert.match(setEnabledBody, /\.filter\(/);
    assert.match(setEnabledBody, /\.concat\(/);
    assert.doesNotMatch(setEnabledBody, /\.(?:push|splice|pop|shift|unshift)\(/, "list helpers must build fresh arrays");
    assert.doesNotMatch(setEnabledBody, /Config\.(?:bar|appearance)\./, "bar cards must not bind global Config directly");

    const moveBody = functionBody(src, "function moveModule(");
    assert.match(moveBody, /root\.moduleList\(cfg\.bar\.modules\)/);
    assert.match(moveBody, /const order = root\.buildModuleOrder\(\)/);
    assert.match(moveBody, /order\.slice\(\)/);
    assert.match(moveBody, /cfg\.bar\.modules\s*=\s*next\.filter\(/);
    assert.doesNotMatch(moveBody, /\bConfig\./);
});

test("BarWorkspacesCard scopes all workspace controls and adds special-workspace window icons", () => {
    assert.ok(fs.existsSync(path.join(root, workspacesRel)), `${workspacesRel} should exist`);
    const src = read(workspacesRel);
    assert.ok(lineCount(src) <= 300, `${workspacesRel}: ${lineCount(src)} lines`);
    assertCardImports(src, workspacesRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Workspaces"/);

    const styleRow = rowBlock(src, "bar.workspaceStyle");
    assert.match(styleRow, /label:\s*"Workspace style"/);
    const styleSegmented = findComponentBlock(styleRow, "Segmented", /value:\s*cfg\.bar\.workspaceStyle\b/, "workspace style segmented");
    assert.match(styleSegmented, /onSelected:\s*value\s*=>\s*cfg\.bar\.workspaceStyle\s*=\s*value/);
    for (const [value, label] of [["shapes", "Shapes"], ["dots", "Dots"], ["numbers", "Numbers"]])
        assert.match(styleSegmented, new RegExp(`value:\\s*"${value}"[^}]*label:\\s*"${label}"`));

    assertScopedSlider(src, "bar.workspaceCount", "cfg.bar.workspaceCount", 3, 10, 1, {
        label: "Workspace count"
    });

    for (const [key, label] of [
        ["activeIndicator", "Active indicator"],
        ["activeTrail", "Active trail"],
        ["occupiedBg", "Occupied background"],
        ["showUnoccupied", "Show unoccupied"],
        ["perMonitor", "Per monitor"],
        ["showWindows", "Show windows"],
        ["showWindowsOnSpecialWorkspaces", "Show windows on special workspaces"]
    ]) {
        assertScopedSwitch(src, `bar.workspaces.${key}`, `cfg.bar.workspaces.${key}`, { label });
    }

    const specialRow = rowBlock(src, "bar.workspaces.showWindowsOnSpecialWorkspaces");
    assert.match(specialRow, /special workspace/i);
    assert.match(specialRow, /window/i);
    assert.match(specialRow, /enabled:\s*cfg\.bar\.workspaces\.showWindows\b/);

    const maxRow = assertScopedSlider(src, "bar.workspaces.maxWindowIcons", "cfg.bar.workspaces.maxWindowIcons", 0, 5, 1, {
        label: "Max window icons"
    });
    assert.match(maxRow, /enabled:\s*cfg\.bar\.workspaces\.showWindows\b/);
    assert.doesNotMatch(src, /\bConfig\./);
});

test("BarActiveWindowCard scopes all four active window switches with title enabled states", () => {
    assert.ok(fs.existsSync(path.join(root, activeWindowRel)), `${activeWindowRel} should exist`);
    const src = read(activeWindowRel);
    assert.ok(lineCount(src) <= 300, `${activeWindowRel}: ${lineCount(src)} lines`);
    assertCardImports(src, activeWindowRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Active window"/);

    assertScopedSwitch(src, "bar.activeWindow.showTitle", "cfg.bar.activeWindow.showTitle", {
        label: "Show title"
    });
    for (const [key, label] of [
        ["showOnHover", "Show on hover"],
        ["compact", "Compact"],
        ["inverted", "Inverted"]
    ]) {
        const row = assertScopedSwitch(src, `bar.activeWindow.${key}`, `cfg.bar.activeWindow.${key}`, { label });
        assert.match(row, /enabled:\s*cfg\.bar\.activeWindow\.showTitle\b/);
    }
    assert.doesNotMatch(src, /\bConfig\./);
});

test("BarTrayCard scopes tray basics without exposing global-only advanced fields", () => {
    assert.ok(fs.existsSync(path.join(root, trayRel)), `${trayRel} should exist`);
    const src = read(trayRel);
    assert.ok(lineCount(src) <= 300, `${trayRel}: ${lineCount(src)} lines`);
    assertCardImports(src, trayRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Tray"/);

    for (const [key, label] of [
        ["background", "Background"],
        ["recolour", "Recolour icons"],
        ["compact", "Compact"]
    ]) {
        assertScopedSwitch(src, `bar.tray.${key}`, `cfg.bar.tray.${key}`, { label });
    }
    assert.doesNotMatch(src, /\bConfig\./);
    assert.doesNotMatch(src, /iconSubs|hiddenIcons/);
});

test("BarPopoutsCard adds three scoped click popout switches with accurate descriptions", () => {
    assert.ok(fs.existsSync(path.join(root, popoutsRel)), `${popoutsRel} should exist`);
    const src = read(popoutsRel);
    assert.ok(lineCount(src) <= 300, `${popoutsRel}: ${lineCount(src)} lines`);
    assertCardImports(src, popoutsRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Popouts"/);
    assert.match(src, /subtitle:\s*"[^"]*(?:popout|popup)[^"]*"/i);

    const activeRow = assertScopedSwitch(src, "bar.popouts.activeWindow", "cfg.bar.popouts.activeWindow", {
        label: "Active window popout",
        pattern: /click/i
    });
    assert.match(activeRow, /window/i);
    assert.match(activeRow, /popout/i);

    const trayRow = assertScopedSwitch(src, "bar.popouts.tray", "cfg.bar.popouts.tray", {
        label: "Tray popout",
        pattern: /right-click|menu/i
    });
    assert.match(trayRow, /tray/i);

    const statusRow = assertScopedSwitch(src, "bar.popouts.statusIcons", "cfg.bar.popouts.statusIcons", {
        label: "Status icon popouts",
        pattern: /click/i
    });
    assert.match(statusRow, /network|bluetooth|audio|battery/i);
    assert.doesNotMatch(src, /\bConfig\./);
});

test("BarClockCard scopes format, date, seconds, icon and background", () => {
    assert.ok(fs.existsSync(path.join(root, clockRel)), `${clockRel} should exist`);
    const src = read(clockRel);
    assert.ok(lineCount(src) <= 300, `${clockRel}: ${lineCount(src)} lines`);
    assertCardImports(src, clockRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Clock"/);

    const formatRow = rowBlock(src, "bar.clockFormat");
    assert.match(formatRow, /label:\s*"Clock format"/);
    const formatSegmented = findComponentBlock(formatRow, "Segmented", /value:\s*cfg\.bar\.clockFormat\b/, "clock format segmented");
    assert.match(formatSegmented, /onSelected:\s*value\s*=>\s*cfg\.bar\.clockFormat\s*=\s*value/);
    for (const [value, label] of [["24h", "24h"], ["12h", "12h"], ["with date", "With date"]])
        assert.match(formatSegmented, new RegExp(`value:\\s*"${value}"[^}]*label:\\s*"${label}"`));

    assertScopedSwitch(src, "bar.showDate", "cfg.bar.showDate", { label: "Show date" });
    for (const [key, label] of [
        ["showSeconds", "Show seconds"],
        ["showIcon", "Show icon"],
        ["background", "Background"]
    ]) {
        assertScopedSwitch(src, `bar.clock.${key}`, `cfg.bar.clock.${key}`, { label });
    }
    assert.doesNotMatch(src, /\bConfig\./);
});

test("BarStatusCard preserves status icon metadata and reorder logic using fresh scoped arrays", () => {
    assert.ok(fs.existsSync(path.join(root, statusRel)), `${statusRel} should exist`);
    const src = read(statusRel);
    assert.ok(lineCount(src) <= 300, `${statusRel}: ${lineCount(src)} lines`);
    assertCardImports(src, statusRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /^import "\.\.\/\.\.\/SettingsEditors\.js" as Editors\s*$/m);
    assert.match(src, /title:\s*"Status icons"/);

    for (const name of ["lockStatus", "kbLayout", "network", "bluetooth", "audio", "microphone", "battery"]) {
        assert.match(src, new RegExp(`"${name}"`), `knownStatusIcons missing ${name}`);
        assert.match(src, new RegExp(`\\b${name}:\\s*\\{\\s*label:`), `statusMeta missing ${name}`);
    }

    const statusDisabledBadge = findComponentBlock(
        src,
        "ScopeOverrideBadge",
        /scopePath:\s*"bar\.statusDisabled"/,
        "bar statusDisabled override badge"
    );
    assert.match(statusDisabledBadge, /scopePath:\s*"bar\.statusDisabled"/);

    const row = rowBlock(src, "bar.statusIcons");
    assert.match(src, /Repeater\s*\{[\s\S]*?model:\s*root\.statusOrder/);
    findComponentBlock(row, "M3Switch", /checked:\s*root\.isStatusEnabled\(statusRow\.modelData\)/, "status switch");
    assert.match(row, /onToggled:\s*checked\s*=>\s*root\.setStatusEnabled\(statusRow\.modelData,\s*checked\)/);
    const upButton = findComponentBlock(row, "IconButton", /icon:\s*"arrow_upward"/, "status up button");
    assert.match(upButton, /onClicked:\s*root\.moveStatusIcon\(statusRow\.index,\s*-1\)/);
    const downButton = findComponentBlock(row, "IconButton", /icon:\s*"arrow_downward"/, "status down button");
    assert.match(downButton, /onClicked:\s*root\.moveStatusIcon\(statusRow\.index,\s*1\)/);
    assert.doesNotMatch(row, /\bConfig\./);

    const statusListBody = functionBody(src, "function statusList(");
    assert.match(statusListBody, /Editors\.asArray\(value\)/);
    assert.match(statusListBody, /filter\(/);

    const buildBody = functionBody(src, "function buildStatusOrder(");
    assert.match(buildBody, /root\.statusList\(cfg\.bar\.statusIcons\)/);
    assert.match(buildBody, /root\.knownStatusIcons/);
    assert.doesNotMatch(buildBody, /\bConfig\./);

    const isEnabledBody = functionBody(src, "function isStatusEnabled(");
    assert.match(isEnabledBody, /root\.statusList\(cfg\.bar\.statusDisabled\)/);
    assert.doesNotMatch(isEnabledBody, /\bConfig\./);

    const setEnabledBody = functionBody(src, "function setStatusEnabled(");
    assert.match(setEnabledBody, /root\.statusList\(cfg\.bar\.statusDisabled\)/);
    assert.match(setEnabledBody, /const changed\s*=/);
    assert.match(setEnabledBody, /if\s*\(!changed\)\s*return;/);
    assert.match(setEnabledBody, /cfg\.bar\.statusDisabled\s*=\s*nextDisabled\s*;/);
    assert.match(setEnabledBody, /\.filter\(/);
    assert.match(setEnabledBody, /\.concat\(/);
    assert.doesNotMatch(setEnabledBody, /\.(?:push|splice|pop|shift|unshift)\(/, "list helpers must build fresh arrays");
    assert.doesNotMatch(setEnabledBody, /\bConfig\./);

    const moveBody = functionBody(src, "function moveStatusIcon(");
    assert.match(moveBody, /root\.buildStatusOrder\(\)/);
    assert.match(moveBody, /order\.slice\(\)/);
    assert.match(moveBody, /cfg\.bar\.statusIcons\s*=\s*next\s*;/);
    assert.doesNotMatch(moveBody, /\bConfig\./);
});

test("BarScrollCard scopes workspace, volume and brightness scroll switches", () => {
    assert.ok(fs.existsSync(path.join(root, scrollRel)), `${scrollRel} should exist`);
    const src = read(scrollRel);
    assert.ok(lineCount(src) <= 300, `${scrollRel}: ${lineCount(src)} lines`);
    assertCardImports(src, scrollRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Scroll actions"/);

    for (const [key, label] of [
        ["workspaces", "Workspaces"],
        ["volume", "Volume"],
        ["brightness", "Brightness"]
    ]) {
        assertScopedSwitch(src, `bar.scrollActions.${key}`, `cfg.bar.scrollActions.${key}`, { label });
    }
    assert.doesNotMatch(src, /\bConfig\./);
});

test("cards cover every bar key with cfg bindings and scopePaths and stay within 300 lines", () => {
    for (const rel of allRels) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        assert.ok(lineCount(read(rel)) <= 300, `${rel}: ${lineCount(read(rel))} lines`);
    }
    for (const rel of [pagesRel, searchRel])
        assert.ok(lineCount(read(rel)) <= 300, `${rel}: ${lineCount(read(rel))} lines`);

    for (const rel of cardRels) {
        const src = read(rel);
        assertCardImports(src, rel);
        assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/, `${rel}: missing cfg`);
        const rowFinder = /SettingRow\s*\{/g;
        let match;
        let rows = 0;
        while ((match = rowFinder.exec(src))) {
            rows++;
            const body = blockAfter(src, match.index);
            assert.match(body, /scopePath:\s*"[^"]+"/, `${rel}: SettingRow #${rows} missing scopePath`);
        }
    }

    const combined = cardRels.map(read).join("\n");
    const withoutBatching = combined.replace(/Config\.batchUpdate\(/g, "");
    assert.doesNotMatch(withoutBatching, /\bConfig\./, "bar cards must not bind global Config directly");

    for (const scopePath of directScopePaths) {
        assert.match(combined, new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`), `missing scopePath ${scopePath}`);
        assert.equal(
            (combined.match(new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`, "g")) || []).length,
            1,
            `duplicate scopePath ${scopePath}`
        );
    }

    for (const pathName of scopedConfigPaths) {
        const escaped = pathName.split(".").map(escapeRegex).join("\\.");
        assert.match(combined, new RegExp(`cfg\\.${escaped}\\b`), `scoped key must bind cfg: ${pathName}`);
        assert.doesNotMatch(combined, new RegExp(`Config\\.${escaped}\\b`), `scoped key must not bind Config: ${pathName}`);
    }

    assert.match(combined, /cfg\.bar\.edge\b/, "bar edge must use the scoped cfg proxy");
});
