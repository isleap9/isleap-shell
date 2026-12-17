import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const sessionRel = "quickshell/modules/settings/pages/SessionPage.qml";
const appsRel = "quickshell/modules/settings/pages/AppsPage.qml";
const languageRel = "quickshell/modules/settings/pages/LanguageRegionPage.qml";
const aboutRel = "quickshell/modules/settings/pages/AboutPage.qml";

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

function hasPath(obj, parts) {
    let current = obj;
    for (const part of parts) {
        if (current === null || typeof current !== "object" || !(part in current))
            return false;
        current = current[part];
    }
    return typeof current !== "undefined";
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

function assertSliderRange(row, scopePath, min, max, step) {
    assert.match(row, /SettingsSlider\s*\{/, `${scopePath}: missing SettingsSlider`);
    const slider = blockAfter(row, row.indexOf("SettingsSlider"));
    assert.match(slider, new RegExp(`minimum:\\s*${escapeRegex(String(min))}\\b`), `${scopePath}: minimum should be ${min}`);
    assert.match(slider, new RegExp(`maximum:\\s*${escapeRegex(String(max))}\\b`), `${scopePath}: maximum should be ${max}`);
    assert.match(slider, new RegExp(`step:\\s*${escapeRegex(String(step))}\\b`), `${scopePath}: step should be ${step}`);
}

function optionsValues(src, propertyName) {
    return vm.runInNewContext("[" + bracketAfter(src, `property var ${propertyName}`) + "]", {}).map(option => option.value);
}

const sessionKeys = [
    "session.enabled",
    "session.dragThreshold",
    "session.vimKeybinds",
    "session.icons.logout",
    "session.icons.shutdown",
    "session.icons.hibernate",
    "session.icons.reboot",
    "session.commands.logout",
    "session.commands.shutdown",
    "session.commands.hibernate",
    "session.commands.reboot",
    "paths.sessionGif",
    "general.sessionGifSpeed"
];

const appsKeys = [
    "general.apps.terminal",
    "general.apps.audio",
    "general.apps.playback",
    "general.apps.explorer",
    "general.logo"
];

const languageKeys = [
    "services.weatherUnits",
    "services.dataUnits",
    "services.clockFormat"
];

test("catalog registers session, apps and language pages in the expected sections and order", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);

    const session = catalog.find(page => page.id === "session");
    assert.ok(session, "catalog missing session page");
    assert.equal(session.perScreen, true);
    assert.equal(session.section, "Shell");
    assert.equal(session.implemented, true);
    assert.notEqual(session.resettable, false);
    assert.ok(ids.indexOf("notifications") < ids.indexOf("session"), "session must come after notifications");

    const apps = catalog.find(page => page.id === "apps");
    assert.ok(apps, "catalog missing apps page");
    assert.equal(apps.perScreen, false);
    assert.equal(apps.section, "Features");
    assert.equal(apps.implemented, true);
    assert.notEqual(apps.resettable, false);
    assert.ok(ids.indexOf("files") < ids.indexOf("apps"), "apps must come after files");

    const language = catalog.find(page => page.id === "language");
    assert.ok(language, "catalog missing language page");
    assert.equal(language.perScreen, false);
    assert.equal(language.section, "System");
    assert.equal(language.implemented, true);
    assert.notEqual(language.resettable, false);
    assert.ok(ids.indexOf("language") < ids.indexOf("services"), "language must come before services");

    for (const page of [session, apps, language]) {
        for (const field of ["title", "subtitle", "icon", "keywords"])
            assert.ok(typeof page[field] === "string" && page[field].length > 0, `${page.id}: ${field} must not be empty`);
    }
});

test("loader maps session, apps and language pages", () => {
    const loader = read(loaderRel);
    const mapping = {
        session: "SessionPage",
        apps: "AppsPage",
        language: "LanguageRegionPage"
    };
    for (const [id, pageType] of Object.entries(mapping)) {
        const match = new RegExp(`case\\s+"${id}":\\s*return\\s+(\\w+)\\s*;`).exec(loader);
        assert.ok(match, `SettingsPageLoader missing ${id} case`);
        assert.match(
            loader,
            new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*${pageType}\\s*\\{\\s*\\}`),
            `${id} loader case must map to ${pageType}`
        );
    }
});

test("search indexes the new pages and controls and every entry points to a real page", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);

    for (const id of ["session", "apps", "language"])
        assert.ok(search.entries.some(entry => entry.page === id), `no search entries for ${id}`);

    const queries = {
        session: ["session", "power menu", "logout", "shutdown", "hibernate", "reboot", "vim", "gif", "command"],
        apps: ["apps", "terminal", "audio", "playback", "explorer", "logo", "argv"],
        language: ["language", "english", "weather", "units", "data", "clock"]
    };
    for (const [id, terms] of Object.entries(queries)) {
        for (const query of terms) {
            const results = search.find(query, catalog);
            assert.ok(results.some(entry => entry.page === id), `search '${query}' has no ${id} result`);
        }
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("new pages stay within 300 lines and resetPage restores global defaults", () => {
    const defaults = loadLibrary(defaultsRel);

    for (const [rel, keys] of [
        [sessionRel, sessionKeys],
        [appsRel, appsKeys],
        [languageRel, languageKeys]
    ]) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);

        for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
            assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);

        const resetBody = functionBody(src, "function resetPage(): void");
        assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/, `${rel}: resetPage must skip monitor scope`);
        assert.doesNotMatch(resetBody, /\bcfg\./, `${rel}: resetPage must write global Config`);

        for (const key of keys) {
            const parts = key.split(".");
            assert.ok(hasPath(defaults, parts), `SettingsDefaults missing ${key}`);
            const isArray = key.startsWith("session.commands.") || key.startsWith("general.apps.");
            const valuePattern = isArray
                ? `Defaults\\.${escapeRegex(key)}\\.slice\\(\\)`
                : `Defaults\\.${escapeRegex(key)}`;
            const assignment = new RegExp(`Config\\.${escapeRegex(key)}\\s*=\\s*${valuePattern}\\s*;`);
            assert.match(resetBody, assignment, `${rel}: resetPage missing ${key}`);
        }
    }

    const about = read(aboutRel);
    assert.ok(lineCount(about) <= 300, `${aboutRel}: ${lineCount(about)} lines`);
});

test("SessionPage binds scoped session keys through cfg with exact ranges and list editors", () => {
    const src = read(sessionRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    for (const key of sessionKeys) {
        assert.match(src, new RegExp(`scopePath:\\s*"${escapeRegex(key)}"`), `SessionPage missing scopePath ${key}`);
        assert.match(src, new RegExp(`\\bcfg\\.${escapeRegex(key)}\\b`), `SessionPage missing cfg.${key} usage`);
    }

    const enabledRow = rowBlock(src, "session.enabled");
    assert.match(enabledRow, /M3Switch\s*\{[\s\S]*?checked:\s*cfg\.session\.enabled/);
    assert.match(enabledRow, /onToggled:\s*checked\s*=>\s*cfg\.session\.enabled\s*=\s*checked/);

    const vimRow = rowBlock(src, "session.vimKeybinds");
    assert.match(vimRow, /M3Switch\s*\{[\s\S]*?checked:\s*cfg\.session\.vimKeybinds/);
    assert.match(vimRow, /onToggled:\s*checked\s*=>\s*cfg\.session\.vimKeybinds\s*=\s*checked/);

    assertSliderRange(rowBlock(src, "session.dragThreshold"), "session.dragThreshold", 0, 200, 5);

    for (const name of ["logout", "shutdown", "hibernate", "reboot"]) {
        const iconRow = rowBlock(src, `session.icons.${name}`);
        assert.match(iconRow, /SettingTextField\s*\{/, `session.icons.${name}: missing SettingTextField`);
        assert.match(iconRow, new RegExp(`text:\\s*cfg\\.session\\.icons\\.${name}\\b`), `session.icons.${name}: missing text binding`);
        assert.match(iconRow, new RegExp(`onEdited:\\s*value\\s*=>\\s*cfg\\.session\\.icons\\.${name}\\s*=\\s*value`), `session.icons.${name}: missing edit handler`);

        const commandRow = rowBlock(src, `session.commands.${name}`);
        assert.match(commandRow, /StringListEditor\s*\{/, `session.commands.${name}: missing StringListEditor`);
        assert.match(commandRow, new RegExp(`value:\\s*cfg\\.session\\.commands\\.${name}\\b`), `session.commands.${name}: missing value binding`);
        assert.match(commandRow, new RegExp(`onEdited:\\s*list\\s*=>\\s*cfg\\.session\\.commands\\.${name}\\s*=\\s*list`), `session.commands.${name}: missing edited handler`);
    }

    const gifPathRow = rowBlock(src, "paths.sessionGif");
    assert.match(gifPathRow, /SettingTextField\s*\{/, "paths.sessionGif: missing SettingTextField");
    assert.match(gifPathRow, /text:\s*cfg\.paths\.sessionGif\b/);
    assert.match(gifPathRow, /onEdited:\s*value\s*=>\s*cfg\.paths\.sessionGif\s*=\s*value/);
    assert.match(src, /FilePicker\s*\{/);
    assert.match(src, /onAccepted:\s*path\s*=>\s*\{?\s*cfg\.paths\.sessionGif\s*=\s*path/);

    const gifSpeedRow = rowBlock(src, "general.sessionGifSpeed");
    assertSliderRange(gifSpeedRow, "general.sessionGifSpeed", 0.1, 2, 0.05);
    assert.match(gifSpeedRow, /value:\s*cfg\.general\.sessionGifSpeed\b/);
    assert.match(gifSpeedRow, /onMoved:\s*value\s*=>\s*cfg\.general\.sessionGifSpeed\s*=\s*value/);
});

test("AppsPage edits default app argv lists and bar logo globally without scoped cfg", () => {
    const src = read(appsRel);
    assert.doesNotMatch(src, /\bcfg\./);
    assert.doesNotMatch(src, /property\s+var\s+cfg\b/);
    assert.doesNotMatch(src, /SettingsScope\.config\b/);

    for (const name of ["terminal", "audio", "playback", "explorer"]) {
        const key = `general.apps.${name}`;
        assert.match(src, new RegExp(`StringListEditor\\s*\\{[\\s\\S]*?value:\\s*Config\\.general\\.apps\\.${name}\\b`), `missing editor for ${key}`);
        assert.match(src, new RegExp(`onEdited:\\s*list\\s*=>\\s*Config\\.general\\.apps\\.${name}\\s*=\\s*list`), `missing editor handler for ${key}`);
    }

    assert.match(src, /Config\.general\.logo\b/);
    assert.match(src, /SettingTextField\s*\{[\s\S]*?text:\s*Config\.general\.logo\b/);
    assert.match(src, /onEdited:\s*value\s*=>\s*Config\.general\.logo\s*=\s*value/);
    assert.match(src, /FilePicker\s*\{/);
    assert.match(src, /onAccepted:\s*path\s*=>\s*Config\.general\.logo\s*=\s*path/);
    assert.match(src, /Config\.general\.logo\s*=\s*""/);
    assert.match(src, /argv/i);
});

test("LanguageRegionPage exposes unit and clock dropdowns without touching inert locale keys", () => {
    const src = read(languageRel);
    assert.doesNotMatch(src, /\bcfg\./);
    assert.doesNotMatch(src, /SettingsScope\.config\b/);

    assert.deepEqual(optionsValues(src, "weatherUnitOptions"), ["auto", "celsius", "fahrenheit", "kelvin"]);
    assert.deepEqual(optionsValues(src, "dataUnitOptions"), ["binary", "decimal"]);
    assert.deepEqual(optionsValues(src, "clockFormatOptions"), ["auto", "twelveHour", "twentyFourHour"]);

    for (const [key, prop, optionsProp] of [
        ["services.weatherUnits", "weatherUnits", "weatherUnitOptions"],
        ["services.dataUnits", "dataUnits", "dataUnitOptions"],
        ["services.clockFormat", "clockFormat", "clockFormatOptions"]
    ]) {
        const dropdownMatch = new RegExp(`SettingDropdown\\s*\\{[\\s\\S]*?current:\\s*Config\\.${escapeRegex(key)}\\b`).exec(src);
        assert.ok(dropdownMatch, `missing SettingDropdown bound to ${key}`);
        assert.match(src, new RegExp(`options:\\s*root\\.${optionsProp}\\b`), `${key}: dropdown must use ${optionsProp}`);
        assert.match(src, new RegExp(`onSelected:\\s*value\\s*=>\\s*Config\\.${escapeRegex(key)}\\s*=\\s*value`), `${key}: missing handler`);
        assert.match(src, new RegExp(`\\bConfig\\.${escapeRegex(key)}\\b`), `${key}: missing Config binding`);
    }

    assert.match(src, /English only/i);
    assert.match(src, /translation/i);
    assert.match(src, /sensorUnits/);
    assert.match(src, /gpuType/);
    assert.doesNotMatch(src, /general\.language/);
    assert.doesNotMatch(src, /Config\.services\.sensorUnits\b/);
    assert.doesNotMatch(src, /Config\.services\.gpuType\b/);
    assert.doesNotMatch(src, /scopePath:\s*"services\.(?:sensorUnits|gpuType)"/);
});

test("AboutPage adds a read-only System information card and keeps existing cards", () => {
    const src = read(aboutRel);

    for (const field of ["hostName", "osName", "osId", "userName"])
        assert.match(src, new RegExp(`SystemInfo\\.${field}\\b`), `AboutPage missing SystemInfo.${field}`);
    assert.match(src, /title:\s*"System information"/);
    assert.match(src, /"--"/);
    assert.match(src, /function\s+displayValue\s*\(/);

    assert.match(src, /title:\s*"Dependencies"/);
    assert.match(src, /title:\s*"Credits"/);
    assert.match(src, /isleap-shell/);
    assert.match(src, /Config\.configPath/);
    assert.match(src, /Colors\.colorsPath/);
    assert.match(src, /dependencies\s*:\s*\[/);

    // Existing dependency probe stays the only process; no new privileged commands.
    assert.equal((src.match(/\bProcess\s*\{/g) ?? []).length, 1, "AboutPage should keep only the existing probe Process");
    assert.doesNotMatch(src, /SystemInfo\.(?:hostName|osName|osId|userName)\s*=/);
});
