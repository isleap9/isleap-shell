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
const pageRel = "quickshell/modules/settings/pages/DashboardPage.qml";
const cardsDir = "quickshell/modules/settings/pages/dashboard";
const generalRel = `${cardsDir}/DashboardGeneralCard.qml`;
const weatherRel = `${cardsDir}/DashboardWeatherCard.qml`;
const resourcesRel = `${cardsDir}/DashboardResourcesCard.qml`;
const performanceRel = `${cardsDir}/DashboardPerformanceCard.qml`;
const mediaRel = `${cardsDir}/DashboardMediaCard.qml`;
const cardRels = [generalRel, weatherRel, resourcesRel, performanceRel, mediaRel];
const allRels = [pageRel, ...cardRels];

const scopedKeys = [
    "enabled",
    "openOnHover",
    "showOnHover",
    "dragThreshold",
    "showDashboard",
    "showMedia",
    "showPerformance",
    "showWeather",
    "showClockSeconds",
    "resources.show",
    "resources.sparklines",
    "resources.barModule",
    "performance.showCpu",
    "performance.showGpu",
    "performance.showMemory",
    "performance.showStorage",
    "performance.showNetwork",
    "performance.showBattery"
];

const globalOnlyKeys = [
    "mediaUpdateInterval",
    "weather.enabled",
    "weather.city",
    "weather.lat",
    "weather.lon",
    "weather.unit",
    "weather.refreshMin",
    "resources.intervalMs"
];

const resetDashboardKeys = [
    "enabled", "openOnHover", "showOnHover", "dragThreshold", "mediaUpdateInterval",
    "showDashboard", "showMedia", "showPerformance", "showWeather", "showClockSeconds",
    "weather.enabled", "weather.city", "weather.lat", "weather.lon", "weather.unit",
    "weather.refreshMin",
    "resources.intervalMs", "resources.show", "resources.sparklines", "resources.barModule",
    "performance.showCpu", "performance.showGpu", "performance.showMemory",
    "performance.showStorage", "performance.showNetwork", "performance.showBattery"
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
    assert.match(src, /\bCard\s*\{/, `${rel}: root should be a Card`);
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

test("catalog registers dashboard as a per-screen Features page with expanded metadata", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);
    const page = catalog.find(entry => entry.id === "dashboard");

    assert.ok(page, "catalog missing dashboard page");
    assert.equal(page.perScreen, true);
    assert.equal(page.section, "Features");
    assert.equal(page.implemented, true);
    assert.notEqual(page.resettable, false);
    assert.ok(ids.indexOf("launcher") < ids.indexOf("dashboard"), "dashboard must come after launcher");
    assert.ok(ids.indexOf("dashboard") < ids.indexOf("files"), "dashboard must come before files");

    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof page[field] === "string" && page[field].length > 0, `dashboard: ${field} must not be empty`);
    assert.match(page.subtitle, /per-monitor|per monitor/i);
    assert.match(page.subtitle, /weather/i);
    assert.match(page.subtitle, /resource|performance|media/i);
    for (const pattern of [
        /enabled/i,
        /open on hover|openOnHover/i,
        /show on hover|showOnHover/i,
        /drag threshold|dragThreshold/i,
        /media update|mediaUpdateInterval/i,
        /weather/i,
        /resource/i,
        /sparklines?/i,
        /performance/i,
        /media gif|mediaGif/i,
        /speed|beat|bpm/i,
        /location override|weatherLocation/i,
        /per monitor|per-monitor/i
    ]) {
        assert.match(page.keywords, pattern);
    }
});

test("loader maps dashboard to DashboardPage and search indexes existing and new controls", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);
    const loader = read(loaderRel);

    const match = /case\s+"dashboard":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing dashboard case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*DashboardPage\\s*\\{\\s*\\}`),
        "dashboard loader case must map to DashboardPage"
    );

    const entries = search.entries.filter(entry => entry.page === "dashboard");
    assert.ok(entries.length >= 20, `expected existing and new dashboard search entries, found ${entries.length}`);
    for (const [label, pattern] of [
        ["enabled", /enabled/i],
        ["open on hover", /open on hover|openOnHover/i],
        ["show on hover", /show on hover|showOnHover/i],
        ["drag threshold", /drag threshold|dragThreshold/i],
        ["tabs", /tabs?/i],
        ["clock seconds", /clock seconds|showClockSeconds/i],
        ["media update interval", /media update|mediaUpdateInterval/i],
        ["weather location", /weather.*(?:location|city)|city.*coordinates/i],
        ["weather override", /location override|weatherLocation/i],
        ["weather units", /units?/i],
        ["weather refresh interval", /refresh/i],
        ["resource poll interval", /poll interval|resources\.intervalMs|intervalMs/i],
        ["resource rings", /rings?/i],
        ["sparklines", /sparkline/i],
        ["compact bar module", /bar resources|bar module|barModule/i],
        ["performance widgets", /performance/i],
        ["media gif", /media GIF|mediaGif/i],
        ["gif speed / beat adjustment", /speed|beat|bpm/i],
        ["scope controls", /scope|per monitor|per-monitor/i]
    ]) {
        assert.ok(
            entries.some(entry => pattern.test(entry.title + " " + entry.description + " " + entry.keywords)),
            `no dashboard search entry covers ${label}`
        );
    }

    for (const query of [
        "dashboard", "enabled", "show on hover", "drag threshold", "media update",
        "media interval", "sparklines", "media gif", "gif speed", "beat",
        "location override", "weather override", "resource rings", "performance widgets"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "dashboard"), `search '${query}' has no dashboard result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("dashboard defaults and scope classification cover every live key", () => {
    const defaults = loadLibrary(defaultsRel);
    const screenConfig = loadLibrary(screenConfigRel);
    const dashboard = defaults.dashboard;

    assert.equal(dashboard.enabled, true);
    assert.equal(dashboard.openOnHover, true);
    assert.equal(dashboard.showOnHover, true);
    assert.equal(dashboard.dragThreshold, 50);
    assert.equal(dashboard.mediaUpdateInterval, 500);
    assert.equal(dashboard.showClockSeconds, false);
    assert.deepEqual(dashboard.resources.show, ["cpu", "ram", "storage"]);
    assert.equal(dashboard.resources.intervalMs, 2000);
    assert.equal(dashboard.resources.sparklines, true);
    assert.equal(dashboard.resources.barModule, false);
    assert.equal(dashboard.weather.unit, "metric");
    assert.equal(dashboard.weather.refreshMin, 30);
    assert.equal(defaults.general.mediaGifSpeedAdjustment, 300);
    assert.equal(defaults.paths.mediaGif, "");
    assert.equal(defaults.services.weatherLocation, "");

    for (const key of [...scopedKeys, ...globalOnlyKeys])
        assert.notStrictEqual(getPath(dashboard, key), undefined, `Defaults.dashboard missing ${key}`);

    for (const key of globalOnlyKeys) {
        const scopePath = `dashboard.${key}`;
        assert.equal(screenConfig.isGlobalOnly(scopePath), true, `${scopePath} must be global-only`);
        assert.equal(screenConfig.isObjectPath(scopePath), false, `${scopePath} must be a leaf path`);
    }
    for (const key of scopedKeys) {
        const scopePath = `dashboard.${key}`;
        assert.equal(screenConfig.isGlobalOnly(scopePath), false, `${scopePath} must be per-monitor`);
        assert.equal(screenConfig.isObjectPath(scopePath), false, `${scopePath} must be a leaf path`);
    }

    for (const pathName of ["paths.mediaGif", "general.mediaGifSpeedAdjustment"]) {
        assert.equal(screenConfig.isGlobalOnly(pathName), false, `${pathName} must be per-monitor`);
        assert.equal(screenConfig.isObjectPath(pathName), false, `${pathName} must be a leaf path`);
    }
    assert.equal(screenConfig.isGlobalOnly("services.weatherLocation"), true, "services.weatherLocation must be global-only");
    assert.equal(screenConfig.isObjectPath("services.weatherLocation"), false, "services.weatherLocation must be a leaf path");
});

test("ScreenConfig proxy writes scoped dashboard lists as sparse overlays and locks global-only keys", () => {
    const S = loadQmlLibrary(path.join(root, screenConfigRel), ["makeRoot"]);
    const globalRoot = {
        dashboard: {
            enabled: true,
            showOnHover: true,
            mediaUpdateInterval: 500,
            weather: { enabled: true },
            resources: { show: ["cpu", "ram", "storage"], sparklines: true, intervalMs: 2000 },
            performance: { showCpu: true }
        },
        services: { weatherLocation: "" },
        paths: { mediaGif: "" },
        general: { mediaGifSpeedAdjustment: 300 }
    };
    const layer = {
        overrides: {},
        loadError: "",
        writeOverrides(next) { this.written = next; this.overrides = next; }
    };
    const cfg = S.makeRoot(globalRoot, layer);

    cfg.dashboard.resources.show = ["cpu", "storage"];
    assert.deepEqual(layer.written, { dashboard: { resources: { show: ["cpu", "storage"] } } });
    assert.deepEqual(cfg.dashboard.resources.show, ["cpu", "storage"]);

    cfg.dashboard.enabled = false;
    cfg.dashboard.showOnHover = false;
    assert.deepEqual(layer.written, {
        dashboard: {
            enabled: false,
            showOnHover: false,
            resources: { show: ["cpu", "storage"] }
        }
    });

    cfg.dashboard.mediaUpdateInterval = 1000;
    cfg.dashboard.weather.enabled = false;
    cfg.dashboard.resources.intervalMs = 3000;
    cfg.services.weatherLocation = "Berlin";
    assert.deepEqual(layer.written, {
        dashboard: {
            enabled: false,
            showOnHover: false,
            resources: { show: ["cpu", "storage"] }
        }
    }, "global-only writes must be ignored");

    cfg.paths.mediaGif = "~/Pictures/dashboard.gif";
    cfg.general.mediaGifSpeedAdjustment = 150;
    assert.equal(layer.written.paths.mediaGif, "~/Pictures/dashboard.gif");
    assert.equal(layer.written.general.mediaGifSpeedAdjustment, 150);
});

test("DashboardPage mounts the five cards in order and resets all controls atomically", () => {
    assert.ok(fs.existsSync(path.join(root, pageRel)), `${pageRel} should exist`);
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${pageRel}: missing ${imp} import`);
    assert.match(src, /^import "dashboard"\s*$/m);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    const order = ["DashboardGeneralCard", "DashboardWeatherCard", "DashboardResourcesCard", "DashboardPerformanceCard", "DashboardMediaCard"];
    for (const card of order)
        assert.match(src, new RegExp(`\\b${card}\\s*\\{[^}]*Layout\\.fillWidth:\\s*true`, "m"), `missing ${card}`);
    for (let i = 1; i < order.length; i++)
        assert.ok(src.indexOf(order[i - 1]) < src.indexOf(order[i]), `${order[i - 1]} must precede ${order[i]}`);

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.doesNotMatch(resetBody, /Config\.dashboard\s*=/);
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.dashboard\s*\)\s*\)/, "resetPage must deep-clone dashboard defaults");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/, "resetPage must complete synchronously");
    assert.doesNotMatch(src, /\bTimer\s*\{/, "DashboardPage must not own a reset Timer");

    for (const key of resetDashboardKeys) {
        const escaped = key.split(".").map(escapeRegex).join("\\.");
        if (key === "resources.show") {
            assert.match(
                resetBody,
                /Config\.dashboard\.resources\.show\s*=\s*defaults\.resources\.show\.slice\(\)\s*;/,
                "resetPage must restore a fresh resources.show array"
            );
        } else {
            assert.match(
                resetBody,
                new RegExp(`Config\\.dashboard\\.${escaped}\\s*=\\s*defaults\\.${escaped}\\s*;`),
                `resetPage missing dashboard.${key}`
            );
        }
    }
    assert.match(resetBody, /Config\.services\.weatherLocation\s*=\s*Defaults\.services\.weatherLocation\s*;/);
    assert.match(resetBody, /Config\.paths\.mediaGif\s*=\s*Defaults\.paths\.mediaGif\s*;/);
    assert.match(resetBody, /Config\.general\.mediaGifSpeedAdjustment\s*=\s*Defaults\.general\.mediaGifSpeedAdjustment\s*;/);
});

test("DashboardGeneralCard scopes opening and tab rows and keeps media interval global", () => {
    assert.ok(fs.existsSync(path.join(root, generalRel)), `${generalRel} should exist`);
    const src = read(generalRel);
    assert.ok(lineCount(src) <= 300, `${generalRel}: ${lineCount(src)} lines`);
    assertCardImports(src, generalRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Dashboard"/);

    const switchKeys = [
        "enabled", "openOnHover", "showOnHover", "showDashboard",
        "showMedia", "showPerformance", "showWeather", "showClockSeconds"
    ];
    for (const key of switchKeys) {
        const scopePath = `dashboard.${key}`;
        const row = rowBlock(src, scopePath);
        findComponentBlock(row, "M3Switch", new RegExp(`checked:\\s*cfg\\.dashboard\\.${key}\\b`), scopePath);
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*cfg\\.dashboard\\.${key}\\s*=\\s*checked`));
        assert.doesNotMatch(row, new RegExp(`Config\\.dashboard\\.${key}\\b`));
    }

    const labels = {
        enabled: "Enabled",
        openOnHover: "Open on hover",
        showOnHover: "Show on hover",
        showDashboard: "Dashboard tab",
        showMedia: "Media tab",
        showPerformance: "Performance tab",
        showWeather: "Weather tab",
        showClockSeconds: "Clock seconds"
    };
    for (const [key, label] of Object.entries(labels))
        assert.match(rowBlock(src, `dashboard.${key}`), new RegExp(`label:\\s*"${escapeRegex(label)}"`));

    const dragRow = rowBlock(src, "dashboard.dragThreshold");
    assert.match(dragRow, /label:\s*"Drag threshold"/);
    assertSliderRange(dragRow, "dashboard.dragThreshold", 5, 200, 5);
    const dragSlider = blockAfter(dragRow, dragRow.indexOf("SettingsSlider"));
    assert.match(dragSlider, /value:\s*cfg\.dashboard\.dragThreshold\b/);
    assert.match(dragSlider, /suffix:\s*" px"/);
    assert.match(dragRow, /onMoved:\s*value\s*=>\s*cfg\.dashboard\.dragThreshold\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(dragRow, /Config\.dashboard\.dragThreshold\b/);

    const mediaRow = rowBlock(src, "dashboard.mediaUpdateInterval");
    assert.match(mediaRow, /label:\s*"Media update interval"/);
    assert.match(mediaRow, /global/i, "media interval should be documented as global-only");
    assertSliderRange(mediaRow, "dashboard.mediaUpdateInterval", 100, 2000, 50);
    const mediaSlider = blockAfter(mediaRow, mediaRow.indexOf("SettingsSlider"));
    assert.match(mediaSlider, /value:\s*Config\.dashboard\.mediaUpdateInterval\b/);
    assert.match(mediaSlider, /suffix:\s*" ms"/);
    assert.match(mediaRow, /onMoved:\s*value\s*=>\s*Config\.dashboard\.mediaUpdateInterval\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(mediaRow, /\bcfg\.dashboard\.mediaUpdateInterval\b/);
});

test("DashboardWeatherCard keeps global weather fields, geocoding side effects and location override", () => {
    assert.ok(fs.existsSync(path.join(root, weatherRel)), `${weatherRel} should exist`);
    const src = read(weatherRel);
    assert.ok(lineCount(src) <= 300, `${weatherRel}: ${lineCount(src)} lines`);
    assertCardImports(src, weatherRel);
    assert.doesNotMatch(src, /\bcfg\./, "weather card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "weather card is global-only");
    assert.match(src, /title:\s*"Weather"/);

    const enabledRow = rowBlock(src, "dashboard.weather.enabled");
    findComponentBlock(enabledRow, "M3Switch", /checked:\s*Config\.dashboard\.weather\.enabled\b/, "weather enabled switch");
    assert.match(enabledRow, /onToggled:\s*checked\s*=>\s*Config\.dashboard\.weather\.enabled\s*=\s*checked/);

    const cityRow = rowBlock(src, "dashboard.weather.city");
    assert.match(cityRow, /label:\s*"City"/);
    findComponentBlock(cityRow, "SettingTextField", /text:\s*Config\.dashboard\.weather\.city\b/, "weather city field");
    assert.match(cityRow, /onEdited:\s*value\s*=>\s*Config\.dashboard\.weather\.city\s*=\s*value/);

    for (const field of ["lat", "lon"]) {
        const scopePath = `dashboard.weather.${field}`;
        const row = rowBlock(src, scopePath);
        findComponentBlock(
            row,
            "SettingTextField",
            new RegExp(`text:\\s*root\\.formatCoordinate\\(Config\\.dashboard\\.weather\\.${field}\\)`),
            `${scopePath} field`
        );
        assert.match(row, new RegExp(`onEdited:\\s*value\\s*=>\\s*root\\.setCoordinate\\("${field}",\\s*value\\)`));
        assert.doesNotMatch(row, /\bcfg\.dashboard\.weather\./);
    }

    const formatCoordinateBody = functionBody(src, "function formatCoordinate(");
    assert.match(formatCoordinateBody, /=== null/);
    assert.match(formatCoordinateBody, /=== undefined/);
    assert.match(formatCoordinateBody, /isFinite\(/);
    assert.match(formatCoordinateBody, /toFixed\(4\)/);

    const setCoordinateBody = functionBody(src, "function setCoordinate(");
    assert.match(setCoordinateBody, /String\(text \?\? ""\)\.trim\(\)/);
    assert.match(setCoordinateBody, /trimmed\.length === 0/);
    assert.match(setCoordinateBody, /Config\.dashboard\.weather\[field\]\s*=\s*null/);
    assert.match(setCoordinateBody, /isFinite\(value\)/);
    assert.match(setCoordinateBody, /Config\.dashboard\.weather\[field\]\s*=\s*value/);
    assert.doesNotMatch(setCoordinateBody, /\bcfg\./);

    const unitRow = rowBlock(src, "dashboard.weather.unit");
    assert.match(unitRow, /label:\s*"Units"/);
    assert.match(unitRow, /Segmented\s*\{/);
    assert.match(unitRow, /value:\s*Config\.dashboard\.weather\.unit\b/);
    assert.match(unitRow, /onSelected:\s*value\s*=>\s*Config\.dashboard\.weather\.unit\s*=\s*value/);
    assert.match(unitRow, /label:\s*"Metric"/);
    assert.match(unitRow, /label:\s*"Imperial"/);
    assert.match(unitRow, /value:\s*"metric"/);
    assert.match(unitRow, /value:\s*"imperial"/);

    const refreshRow = rowBlock(src, "dashboard.weather.refreshMin");
    assert.match(refreshRow, /label:\s*"Refresh interval"/);
    assertSliderRange(refreshRow, "dashboard.weather.refreshMin", 5, 180, 5);
    const refreshSlider = blockAfter(refreshRow, refreshRow.indexOf("SettingsSlider"));
    assert.match(refreshSlider, /value:\s*Config\.dashboard\.weather\.refreshMin\b/);
    assert.match(refreshRow, /onMoved:\s*value\s*=>\s*Config\.dashboard\.weather\.refreshMin\s*=\s*Math\.round\(value\)/);

    const overrideRow = rowBlock(src, "services.weatherLocation");
    assert.match(overrideRow, /label:\s*"Location override"/);
    assert.match(overrideRow, /precedence/i);
    assert.match(overrideRow, /dashboard/i);
    assert.match(overrideRow, /city/i);
    assert.match(overrideRow, /coordinates?/i);
    assert.match(overrideRow, /empty/i);
    assert.match(overrideRow, /fall ?back/i);
    findComponentBlock(overrideRow, "SettingTextField", /text:\s*Config\.services\.weatherLocation\b/, "location override field");
    assert.match(overrideRow, /onEdited:\s*value\s*=>\s*Config\.services\.weatherLocation\s*=\s*value/);
    assert.doesNotMatch(overrideRow, /\bcfg\.services\.weatherLocation\b/);
});

test("DashboardResourcesCard uses scoped metric chips and keeps poll interval global", () => {
    assert.ok(fs.existsSync(path.join(root, resourcesRel)), `${resourcesRel} should exist`);
    const src = read(resourcesRel);
    assert.ok(lineCount(src) <= 300, `${resourcesRel}: ${lineCount(src)} lines`);
    assertCardImports(src, resourcesRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"System resources"/);

    const intervalRow = rowBlock(src, "dashboard.resources.intervalMs");
    assert.match(intervalRow, /label:\s*"Poll interval"/);
    assert.match(intervalRow, /global/i);
    assertSliderRange(intervalRow, "dashboard.resources.intervalMs", 500, 10000, 250);
    const intervalSlider = blockAfter(intervalRow, intervalRow.indexOf("SettingsSlider"));
    assert.match(intervalSlider, /value:\s*Config\.dashboard\.resources\.intervalMs\b/);
    assert.match(intervalRow, /onMoved:\s*value\s*=>\s*Config\.dashboard\.resources\.intervalMs\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(intervalRow, /\bcfg\.dashboard\.resources\.intervalMs\b/);

    const ringsRow = rowBlock(src, "dashboard.resources.show");
    assert.match(ringsRow, /Chip\s*\{/);
    for (const [metric, label] of [["cpu", "CPU"], ["ram", "RAM"], ["storage", "Storage"]]) {
        const chip = findComponentBlock(
            ringsRow,
            "Chip",
            new RegExp(`hasMetric\\("${metric}"\\)`),
            `${metric} ring chip`
        );
        assert.match(chip, new RegExp(`label:\\s*"${label}"`));
        assert.match(chip, new RegExp(`selected:\\s*root\\.hasMetric\\("${metric}"\\)`));
        assert.match(chip, new RegExp(`onClicked:\\s*root\\.setMetric\\("${metric}",\\s*!root\\.hasMetric\\("${metric}"\\)\\)`));
    }
    assert.doesNotMatch(ringsRow, /Config\.dashboard\.resources\.show\b/);

    const metricListBody = functionBody(src, "function metricList(");
    assert.match(metricListBody, /Array\.isArray\(/);
    assert.match(metricListBody, /\.slice\(\)/);
    assert.match(metricListBody, /values/);

    const hasMetricBody = functionBody(src, "function hasMetric(");
    assert.match(hasMetricBody, /metricList\(cfg\.dashboard\.resources\.show\)/);
    assert.match(hasMetricBody, /indexOf\(name\)\s*!==\s*-1/);

    const setMetricBody = functionBody(src, "function setMetric(");
    assert.match(setMetricBody, /metricList\(cfg\.dashboard\.resources\.show\)/);
    assert.match(setMetricBody, /\["cpu",\s*"ram",\s*"storage"\]/);
    assert.match(setMetricBody, /order\.filter\(/);
    assert.match(setMetricBody, /cfg\.dashboard\.resources\.show\s*=\s*next/);
    assert.doesNotMatch(setMetricBody, /\.(?:push|splice|pop|shift|unshift)\(/);
    assert.doesNotMatch(setMetricBody, /\bConfig\.dashboard\.resources\.show\b/);

    const sparkRow = rowBlock(src, "dashboard.resources.sparklines");
    assert.match(sparkRow, /label:\s*"Sparklines"/);
    findComponentBlock(sparkRow, "M3Switch", /checked:\s*cfg\.dashboard\.resources\.sparklines\b/, "sparklines switch");
    assert.match(sparkRow, /onToggled:\s*checked\s*=>\s*cfg\.dashboard\.resources\.sparklines\s*=\s*checked/);
    assert.doesNotMatch(sparkRow, /Config\.dashboard\.resources\.sparklines\b/);

    const barRow = rowBlock(src, "dashboard.resources.barModule");
    assert.match(barRow, /label:\s*"Compact bar module"/);
    findComponentBlock(barRow, "M3Switch", /checked:\s*cfg\.dashboard\.resources\.barModule\b/, "bar module switch");
    assert.match(barRow, /onToggled:\s*checked\s*=>\s*cfg\.dashboard\.resources\.barModule\s*=\s*checked/);
    assert.doesNotMatch(barRow, /Config\.dashboard\.resources\.barModule\b/);
});

test("DashboardPerformanceCard scopes all six performance widget switches", () => {
    assert.ok(fs.existsSync(path.join(root, performanceRel)), `${performanceRel} should exist`);
    const src = read(performanceRel);
    assert.ok(lineCount(src) <= 300, `${performanceRel}: ${lineCount(src)} lines`);
    assertCardImports(src, performanceRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Performance tab widgets"/);

    const keys = ["showCpu", "showGpu", "showMemory", "showStorage", "showNetwork", "showBattery"];
    for (const key of keys) {
        const scopePath = `dashboard.performance.${key}`;
        const row = rowBlock(src, scopePath);
        findComponentBlock(row, "M3Switch", new RegExp(`checked:\\s*cfg\\.dashboard\\.performance\\.${key}\\b`), scopePath);
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*cfg\\.dashboard\\.performance\\.${key}\\s*=\\s*checked`));
        assert.doesNotMatch(row, new RegExp(`Config\\.dashboard\\.performance\\.${key}\\b`));
    }
    for (const label of ["CPU card", "GPU card", "Memory card", "Storage card", "Network card", "Battery tank"])
        assert.match(src, new RegExp(`label:\\s*"${label}"`));
});

test("DashboardMediaCard scopes media GIF path and beat speed adjustment", () => {
    assert.ok(fs.existsSync(path.join(root, mediaRel)), `${mediaRel} should exist`);
    const src = read(mediaRel);
    assert.ok(lineCount(src) <= 300, `${mediaRel}: ${lineCount(src)} lines`);
    assertCardImports(src, mediaRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Media"/);
    assert.doesNotMatch(src, /paths\.sessionGif\b/, "session GIF stays on Session page");

    const gifRow = rowBlock(src, "paths.mediaGif");
    assert.match(gifRow, /label:\s*"Media GIF path"/);
    assert.match(gifRow, /empty/i);
    assert.match(gifRow, /hide|no GIF/i);
    assert.match(gifRow, /~\/|file:/i);
    const gifField = findComponentBlock(gifRow, "SettingTextField", /text:\s*cfg\.paths\.mediaGif\b/, "media GIF path field");
    assert.match(gifField, /onEdited:\s*value\s*=>\s*cfg\.paths\.mediaGif\s*=\s*value/);
    assert.doesNotMatch(gifRow, /Config\.paths\.mediaGif\b/);

    const speedRow = rowBlock(src, "general.mediaGifSpeedAdjustment");
    assert.match(speedRow, /label:\s*"GIF speed adjustment"/);
    assert.match(speedRow, /BPM/i);
    assert.match(speedRow, /max\(1,\s*value\)/i);
    assert.match(speedRow, /divid|Audio\.beatTracker\.bpm/i);
    assertSliderRange(speedRow, "general.mediaGifSpeedAdjustment", 50, 2000, 10);
    const speedSlider = blockAfter(speedRow, speedRow.indexOf("SettingsSlider"));
    assert.match(speedSlider, /value:\s*cfg\.general\.mediaGifSpeedAdjustment\b/);
    assert.match(speedRow, /onMoved:\s*value\s*=>\s*cfg\.general\.mediaGifSpeedAdjustment\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(speedRow, /Config\.general\.mediaGifSpeedAdjustment\b/);
});

test("cards cover every dashboard key once with correct scope binding and stay within 300 lines", () => {
    for (const rel of allRels) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        assert.ok(lineCount(read(rel)) <= 300, `${rel}: ${lineCount(read(rel))} lines`);
    }
    const combined = cardRels.map(read).join("\n");

    for (const key of scopedKeys) {
        const scopePath = `dashboard.${key}`;
        assert.match(combined, new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`), `missing scopePath ${scopePath}`);
        assert.equal(
            (combined.match(new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`, "g")) || []).length,
            1,
            `duplicate scopePath ${scopePath}`
        );
    }
    for (const key of globalOnlyKeys) {
        const scopePath = `dashboard.${key}`;
        assert.match(combined, new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`), `missing scopePath ${scopePath}`);
        assert.equal(
            (combined.match(new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`, "g")) || []).length,
            1,
            `duplicate scopePath ${scopePath}`
        );
    }

    const scopedPaths = [
        ...scopedKeys.map(key => `dashboard.${key}`),
        "paths.mediaGif",
        "general.mediaGifSpeedAdjustment"
    ];
    const globalPaths = [
        ...globalOnlyKeys.map(key => `dashboard.${key}`),
        "services.weatherLocation"
    ];
    for (const pathName of scopedPaths) {
        const scopePath = pathName;
        assert.match(combined, new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`), `missing scopePath ${scopePath}`);
        assert.equal(
            (combined.match(new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`, "g")) || []).length,
            1,
            `duplicate scopePath ${scopePath}`
        );
        const escaped = pathName.split(".").map(escapeRegex).join("\\.");
        assert.match(combined, new RegExp(`cfg\\.${escaped}\\b`), `scoped key must bind cfg: ${pathName}`);
        assert.doesNotMatch(combined, new RegExp(`Config\\.${escaped}\\b`), `scoped key must not bind Config directly: ${pathName}`);
    }
    for (const pathName of globalPaths) {
        const escaped = pathName.split(".").map(escapeRegex).join("\\.");
        assert.match(combined, new RegExp(`Config\\.${escaped}\\b`), `global-only key must bind Config: ${pathName}`);
        assert.doesNotMatch(combined, new RegExp(`cfg\\.${escaped}\\b`), `global-only key must not bind cfg: ${pathName}`);
    }

    assert.doesNotMatch(combined, /paths\.sessionGif\b/, "session GIF belongs on Session page");
    assert.doesNotMatch(read(pageRel), /paths\.sessionGif\b/, "session GIF belongs on Session page");

    for (const rel of [pagesRel, searchRel]) {
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
    }
});
