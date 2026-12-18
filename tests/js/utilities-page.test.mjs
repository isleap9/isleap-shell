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
const editorsRel = "quickshell/modules/settings/SettingsEditors.js";
const pageRel = "quickshell/modules/settings/pages/UtilitiesPage.qml";
const cardsDir = "quickshell/modules/settings/pages/utilities";
const generalRel = `${cardsDir}/UtilitiesGeneralCard.qml`;
const quickCardRel = `${cardsDir}/UtilitiesQuickTogglesCard.qml`;
const toastsRel = `${cardsDir}/UtilitiesToastsCard.qml`;
const editorRel = "quickshell/modules/settings/editors/QuickTogglesEditor.qml";

const knownQuickToggles = [
    { id: "wifi", icon: "wifi", label: "Wi-Fi" },
    { id: "bluetooth", icon: "bluetooth", label: "Bluetooth" },
    { id: "mic", icon: "mic", label: "Microphone" },
    { id: "settings", icon: "settings", label: "Settings" },
    { id: "gameMode", icon: "gamepad", label: "Game mode" },
    { id: "wallpaperPlaying", icon: "smart_display", label: "Wallpaper playback" },
    { id: "dnd", icon: "notifications_off", label: "Do not disturb" },
    { id: "vpn", icon: "vpn_key", label: "VPN" }
];

const toastFlags = [
    "configLoaded",
    "chargingChanged",
    "gameModeChanged",
    "dndChanged",
    "audioOutputChanged",
    "audioInputChanged",
    "capsLockChanged",
    "numLockChanged",
    "kbLayoutChanged",
    "kbLimit",
    "vpnChanged",
    "nowPlaying"
];

const toastLabels = [
    "Config loaded",
    "Charging changed",
    "Game mode changed",
    "Do not disturb changed",
    "Audio output changed",
    "Audio input changed",
    "Caps Lock changed",
    "Num Lock changed",
    "Keyboard layout changed",
    "Keyboard layout limit",
    "VPN changed",
    "Now playing"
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

const E = loadQmlLibrary(path.join(root, editorsRel), ["asArray", "parseCurveText", "formatCurveText", "clampNumber", "normalizeQuickToggles"]);

test("catalog registers utilities in Shell after sidebar and before osd as a per-screen page", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);
    const page = catalog.find(entry => entry.id === "utilities");

    assert.ok(page, "catalog missing utilities page");
    assert.equal(page.perScreen, true);
    assert.equal(page.section, "Shell");
    assert.equal(page.implemented, true);
    assert.notEqual(page.resettable, false);
    assert.ok(ids.indexOf("utilities") > ids.indexOf("sidebar"), "utilities must come after sidebar");
    assert.ok(ids.indexOf("utilities") < ids.indexOf("osd"), "utilities must come before osd");

    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof page[field] === "string" && page[field].length > 0, `utilities: ${field} must not be empty`);
    assert.match(page.keywords, /utilities/i);
    assert.match(page.keywords, /quick toggle/i);
    assert.match(page.keywords, /toast/i);
    assert.match(page.keywords, /cards/i);
});

test("loader maps utilities to UtilitiesPage and search indexes general, cards, quick toggles and status toasts", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);
    const loader = read(loaderRel);

    const match = /case\s+"utilities":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing utilities case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*UtilitiesPage\\s*\\{\\s*\\}`),
        "utilities loader case must map to UtilitiesPage"
    );

    assert.ok(search.entries.some(entry => entry.page === "utilities"), "no search entries for utilities");
    for (const query of [
        "utilities", "panel", "keep awake", "recorder", "quick toggles", "wifi",
        "bluetooth", "reorder", "status toasts", "fullscreen", "config loaded",
        "caps lock", "keyboard layout", "now playing", "vpn"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "utilities"), `search '${query}' has no utilities result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("defaults carry the complete utilities shape used by the page", () => {
    const defaults = loadLibrary(defaultsRel);
    const utilities = defaults.utilities;

    for (const key of ["enabled", "showOnHover"])
        assert.equal(typeof utilities[key], "boolean", `utilities.${key} must be boolean`);
    assert.equal(typeof utilities.maxToasts, "number");
    for (const key of ["keepAwake", "recorder", "quickToggles"])
        assert.equal(typeof utilities.cards[key], "boolean", `utilities.cards.${key} must be boolean`);
    assert.ok(Array.isArray(utilities.quickToggles), "utilities.quickToggles must be an array");
    assert.deepEqual(utilities.quickToggles.map(entry => entry.id), knownQuickToggles.map(entry => entry.id));
    assert.equal(utilities.toasts.fullscreen, "off");
    for (const key of toastFlags)
        assert.equal(typeof utilities.toasts[key], "boolean", `utilities.toasts.${key} must be boolean`);
    assert.deepEqual(Object.keys(utilities.toasts).sort(), ["fullscreen", ...toastFlags].sort());
});

test("UtilitiesPage mounts the three scoped cards and resets all utilities defaults atomically in global scope", () => {
    assert.ok(fs.existsSync(path.join(root, pageRel)), `${pageRel} should exist`);
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${pageRel}: missing ${imp} import`);
    assert.match(src, /import\s+["']utilities["']/);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    for (const card of ["UtilitiesGeneralCard", "UtilitiesQuickTogglesCard", "UtilitiesToastsCard"])
        assert.match(src, new RegExp(`\\b${card}\\s*\\{[^}]*Layout\\.fillWidth:\\s*true`), `missing ${card}`);

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.utilities\s*\)\s*\)/, "resetPage must deep-clone defaults");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/);

    const resetPaths = [
        "utilities.enabled",
        "utilities.showOnHover",
        "utilities.maxToasts",
        "utilities.cards.keepAwake",
        "utilities.cards.recorder",
        "utilities.cards.quickToggles",
        "utilities.quickToggles",
        "utilities.toasts.fullscreen",
        ...toastFlags.map(key => `utilities.toasts.${key}`)
    ];
    for (const key of resetPaths) {
        const dotted = key.split(".").map(escapeRegex).join("\\.");
        const relative = key.replace(/^utilities\./, "").split(".").map(escapeRegex).join("\\.");
        assert.match(
            resetBody,
            new RegExp(`Config\\.${dotted}\\s*=\\s*utilities\\.${relative}\\s*;`),
            `resetPage missing ${key}`
        );
    }
});

test("UtilitiesGeneralCard binds scoped general rows and card switches", () => {
    assert.ok(fs.existsSync(path.join(root, generalRel)), `${generalRel} should exist`);
    const src = read(generalRel);
    assert.ok(lineCount(src) <= 300, `${generalRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${generalRel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    for (const key of ["utilities.enabled", "utilities.showOnHover"]) {
        const row = rowBlock(src, key);
        findComponentBlock(row, "M3Switch", new RegExp(`checked:\\s*cfg\\.${escapeRegex(key)}\\b`), key);
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*cfg\\.${escapeRegex(key)}\\s*=\\s*checked`));
    }

    const toastRow = rowBlock(src, "utilities.maxToasts");
    const slider = findComponentBlock(toastRow, "SettingsSlider", /value:\s*cfg\.utilities\.maxToasts\b/, "maxToasts");
    assert.match(slider, /minimum:\s*1\b/);
    assert.match(slider, /maximum:\s*10\b/);
    assert.match(slider, /step:\s*1\b/);
    assert.match(toastRow, /onMoved:\s*value\s*=>\s*cfg\.utilities\.maxToasts\s*=\s*Math\.round\(value\)/);

    for (const key of ["keepAwake", "recorder", "quickToggles"]) {
        const scopePath = `utilities.cards.${key}`;
        const row = rowBlock(src, scopePath);
        findComponentBlock(row, "M3Switch", new RegExp(`checked:\\s*cfg\\.${escapeRegex(scopePath)}\\b`), scopePath);
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*cfg\\.${escapeRegex(scopePath)}\\s*=\\s*checked`));
    }
});

test("UtilitiesQuickTogglesCard edits the scoped quick toggle list through QuickTogglesEditor", () => {
    assert.ok(fs.existsSync(path.join(root, quickCardRel)), `${quickCardRel} should exist`);
    const src = read(quickCardRel);
    assert.ok(lineCount(src) <= 300, `${quickCardRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings", "qs\\.modules\\.settings\\.editors"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${quickCardRel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /scopePath:\s*"utilities\.quickToggles"/);

    const editorBlock = findComponentBlock(
        src,
        "QuickTogglesEditor",
        /value:\s*cfg\.utilities\.quickToggles\b/,
        "quick toggles editor"
    );
    assert.match(editorBlock, /onEdited:\s*list\s*=>\s*cfg\.utilities\.quickToggles\s*=\s*list/);
});

test("QuickTogglesEditor exposes the known definitions, reorder controls, switches and pure normalization", () => {
    assert.ok(fs.existsSync(path.join(root, editorRel)), `${editorRel} should exist`);
    const src = read(editorRel);
    assert.ok(lineCount(src) <= 300, `${editorRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${editorRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);
    assert.match(src, /property\s+var\s+value\s*:\s*\[\s*\]/);
    assert.match(src, /signal\s+edited\s*\(\s*var\s+list\s*\)/);
    assert.match(src, /Editors\.normalizeQuickToggles\(/);
    assert.match(src, /onValueChanged\s*:[\s\S]{0,140}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
    assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,120}syncFromValue/);

    for (const { id, icon, label } of knownQuickToggles) {
        const pattern = new RegExp(
            `\\{[^}]*id:\\s*"${escapeRegex(id)}"[^}]*icon:\\s*"${escapeRegex(icon)}"[^}]*label:\\s*"${escapeRegex(label)}"[^}]*\\}`
        );
        assert.match(src, pattern, `missing known quick toggle definition for ${id}`);
    }

    assert.match(src, /Repeater\s*\{[\s\S]{0,120}model:\s*root\.rows\b/);
    assert.match(src, /icon:\s*"arrow_upward"/);
    assert.match(src, /icon:\s*"arrow_downward"/);
    assert.match(src, /enabled:\s*\w+\.index\s*>\s*0/);
    assert.match(src, /enabled:\s*\w+\.index\s*<\s*root\.rows\.length\s*-\s*1/);
    findComponentBlock(src, "M3Switch", /checked:\s*\w+\.modelData\.enabled\b/, "quick toggle switch");
    assert.match(src, /onToggled:\s*checked\s*=>\s*root\.toggle\(/);
    assert.match(src, /function\s+move\(/);
    assert.match(src, /function\s+toggle\(/);
    assert.match(src, /function\s+commit\(/);

    const commitBody = functionBody(src, "function commit(");
    assert.match(commitBody, /cloneRows\(/);
    assert.match(commitBody, /edited\(/);

    assert.doesNotMatch(src, /\bvalue\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
    assert.doesNotMatch(src, /\bvalue\s*\[[^\]]+\]\s*=/);
});

test("normalizeQuickToggles merges known order, fills disabled defaults, dedupes and keeps unknown entries last", () => {
    const empty = E.normalizeQuickToggles(null);
    assert.deepEqual(empty, knownQuickToggles.map(({ id }) => ({ id, enabled: false })));
    assert.deepEqual(E.normalizeQuickToggles(undefined), knownQuickToggles.map(({ id }) => ({ id, enabled: false })));
    assert.deepEqual(E.normalizeQuickToggles([]), knownQuickToggles.map(({ id }) => ({ id, enabled: false })));

    const defaults = loadLibrary(defaultsRel).utilities;
    const preserved = E.normalizeQuickToggles(defaults.quickToggles);
    assert.deepEqual(preserved, defaults.quickToggles);
    assert.notStrictEqual(preserved, defaults.quickToggles);
    for (let i = 0; i < preserved.length; i++)
        assert.notStrictEqual(preserved[i], defaults.quickToggles[i], "entries must be fresh objects");

    const input = [
        { id: "vpn", enabled: true },
        { id: "wifi", enabled: false },
        { id: "wifi", enabled: true },
        { id: "custom", enabled: true, label: "ignored" },
        { id: "custom", enabled: false },
        { id: "", enabled: true },
        null,
        { enabled: true }
    ];
    const before = JSON.stringify(input);
    const out = E.normalizeQuickToggles(input);
    assert.equal(JSON.stringify(input), before, "input must not be mutated");
    assert.deepEqual(out.map(entry => entry.id), [
        "vpn", "wifi", "bluetooth", "mic", "settings",
        "gameMode", "wallpaperPlaying", "dnd", "custom"
    ]);
    assert.equal(out[0].enabled, true);
    assert.equal(out[1].enabled, false, "first duplicate wins");
    assert.equal(out[out.length - 1].enabled, true);
    assert.deepEqual(out[out.length - 1], { id: "custom", enabled: true });
    for (const entry of out)
        assert.deepEqual(Object.keys(entry).sort(), ["enabled", "id"]);
    assert.notStrictEqual(out, input);

    const listModel = E.normalizeQuickToggles({ values: [{ id: "mic", enabled: true }] });
    assert.equal(listModel[0].id, "mic");
    assert.equal(listModel[0].enabled, true);

    const coerced = E.normalizeQuickToggles([
        { id: "wifi", enabled: 1 },
        { id: "bluetooth", enabled: "true" },
        { id: "mic", enabled: true }
    ]);
    assert.equal(coerced[0].enabled, true);
    assert.equal(coerced[1].enabled, false);
    assert.equal(coerced[2].enabled, true);
});

test("UtilitiesToastsCard binds all 13 toast rows to global Config with scope paths and offers fullscreen options", () => {
    assert.ok(fs.existsSync(path.join(root, toastsRel)), `${toastsRel} should exist`);
    const src = read(toastsRel);
    assert.ok(lineCount(src) <= 300, `${toastsRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${toastsRel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /global/i);
    assert.doesNotMatch(src, /\bcfg\./, "toasts card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "toasts card is global-only");

    const options = vm.runInNewContext("[" + bracketAfter(src, "fullscreenOptions") + "]", {});
    assert.deepEqual(options.map(option => option.value), ["off", "important", "all"]);
    for (const option of options)
        assert.ok(typeof option.label === "string" && option.label.length > 0, "fullscreen option needs a label");

    const fullscreenRow = rowBlock(src, "utilities.toasts.fullscreen");
    findComponentBlock(
        fullscreenRow,
        "SettingDropdown",
        /current:\s*Config\.utilities\.toasts\.fullscreen\b/,
        "fullscreen dropdown"
    );
    assert.match(fullscreenRow, /options:\s*root\.fullscreenOptions\b/);
    assert.match(fullscreenRow, /onSelected:\s*\w+\s*=>\s*Config\.utilities\.toasts\.fullscreen\s*=\s*\w+/);

    for (let i = 0; i < toastFlags.length; i++) {
        const key = toastFlags[i];
        const scopePath = `utilities.toasts.${key}`;
        const row = rowBlock(src, scopePath);
        findComponentBlock(
            row,
            "M3Switch",
            new RegExp(`checked:\\s*Config\\.utilities\\.toasts\\.${key}\\b`),
            scopePath
        );
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*Config\\.utilities\\.toasts\\.${key}\\s*=\\s*checked`));
        assert.ok(src.includes(`"${toastLabels[i]}"`), `missing toast flag label ${toastLabels[i]}`);
    }

    const scopePaths = [...src.matchAll(/scopePath:\s*"utilities\.toasts\.[^"]+"/g)].map(match => match[0]);
    assert.equal(scopePaths.length, 13, "expected one scopePath for fullscreen plus 12 event flags");
});

test("utilities files stay within 300 lines and never write the global-only toasts through cfg", () => {
    const files = [pageRel, generalRel, quickCardRel, toastsRel, editorRel];
    for (const rel of files) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
        assert.doesNotMatch(src, /\bcfg\.utilities\.toasts\b/, `${rel}: must not write utilities.toasts through cfg`);
    }
    const editorsSrc = read(editorsRel);
    assert.ok(lineCount(editorsSrc) <= 300, `${editorsRel}: ${lineCount(editorsSrc)} lines`);
});
