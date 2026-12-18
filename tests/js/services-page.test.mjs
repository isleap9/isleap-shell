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
const screenConfigRel = "quickshell/config/ScreenConfig.js";
const lyricsFilesRel = "quickshell/services/LyricsFiles.js";
const pageRel = "quickshell/modules/settings/pages/ServicesPage.qml";
const cardsDir = "quickshell/modules/settings/pages/services";
const pollingRel = `${cardsDir}/ServicesPollingCard.qml`;
const mediaRel = `${cardsDir}/ServicesMediaCard.qml`;
const inputRel = `${cardsDir}/ServicesInputCard.qml`;
const tuningRel = `${cardsDir}/ServicesTuningCard.qml`;
const editorRel = "quickshell/modules/settings/editors/PlayerAliasesEditor.qml";
const cardRels = [pollingRel, mediaRel, inputRel, tuningRel];

const controlPaths = [
    "services.weather",
    "services.battery",
    "services.lyricsBackend",
    "services.defaultPlayer",
    "services.playerAliases",
    "services.audioIncrement",
    "services.brightnessIncrement",
    "services.maxVolume",
    "services.visualiserBars",
    "dashboard.mediaUpdateInterval",
    "dashboard.resources.intervalMs",
    "nexus.networkRescanInterval",
    "paths.lyricsDir"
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

function rowBlock(src, label) {
    const finder = /SettingRow\s*\{/g;
    let match;
    while ((match = finder.exec(src))) {
        const body = blockAfter(src, match.index);
        if (new RegExp(`label:\\s*"${escapeRegex(label)}"`).test(body))
            return body;
    }
    assert.fail(`missing SettingRow with label ${label}`);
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

function optionsValues(src, propertyName) {
    return vm.runInNewContext("[" + bracketAfter(src, `property var ${propertyName}`) + "]", {});
}

function assertCardShell(src, rel, title) {
    assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
    assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
    for (const imp of cardImports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/, `${rel}: root should be a Card`);
    assert.match(src, new RegExp(`title:\\s*"${escapeRegex(title)}"`), `${rel}: missing title`);
    assert.doesNotMatch(src, /SettingsScope\.config\b/, `${rel}: page is global-only`);
    assert.doesNotMatch(src, /property\s+var\s+cfg\b/, `${rel}: must bind global Config directly`);
}

function assertSliderBlock(row, key, min, max, step) {
    const slider = blockAfter(row, row.indexOf("SettingsSlider"));
    assert.match(slider, new RegExp(`minimum:\\s*${escapeRegex(String(min))}\\b`), `${key}: minimum should be ${min}`);
    assert.match(slider, new RegExp(`maximum:\\s*${escapeRegex(String(max))}\\b`), `${key}: maximum should be ${max}`);
    assert.match(slider, new RegExp(`step:\\s*${escapeRegex(String(step))}\\b`), `${key}: step should be ${step}`);
    assert.match(slider, /decimals:\s*0\b/, `${key}: decimals should be 0`);
    assert.match(slider, /suffix:\s*" ms"/, `${key}: suffix should be ms`);
    assert.match(slider, new RegExp(`value:\\s*Config\\.${escapeRegex(key)}\\b`), `${key}: missing value binding`);
}

function assertStepperBlock(stepper, from, to, step, decimals, suffix) {
    assert.match(stepper, new RegExp(`from:\\s*${escapeRegex(String(from))}\\b`));
    assert.match(stepper, new RegExp(`to:\\s*${escapeRegex(String(to))}\\b`));
    assert.match(stepper, new RegExp(`step:\\s*${escapeRegex(String(step))}\\b`));
    assert.match(stepper, new RegExp(`decimals:\\s*${decimals}\\b`));
    assert.match(stepper, new RegExp(`suffix:\\s*"${escapeRegex(suffix)}"`));
}

test("catalog keeps services global-only with expanded metadata, loader maps it and search indexes new controls", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);
    const page = catalog.find(entry => entry.id === "services");

    assert.ok(page, "catalog missing services page");
    assert.equal(page.perScreen, false, "services must stay global-only");
    assert.equal(page.section, "System");
    assert.equal(page.implemented, true);
    assert.notEqual(page.resettable, false);
    assert.ok(ids.indexOf("language") < ids.indexOf("services"), "services must come after language");
    assert.ok(ids.indexOf("services") < ids.indexOf("keybinds"), "services must come before keybinds");

    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof page[field] === "string" && page[field].length > 0, `services: ${field} must not be empty`);
    for (const pattern of [
        /polling/i,
        /media update|mediaUpdateInterval/i,
        /resource/i,
        /network rescan|networkRescanInterval/i,
        /lyrics/i,
        /lyricsBackend/i,
        /default player|defaultPlayer/i,
        /aliases|playerAliases/i,
        /lyrics directory|lyricsDir/i,
        /audio increment|audioIncrement/i,
        /brightness increment|brightnessIncrement/i,
        /max volume|maxVolume/i,
        /visualiser bars|visualiserBars/i
    ]) {
        assert.match(page.keywords, pattern);
    }

    const loader = read(loaderRel);
    const match = /case\s+"services":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing services case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*ServicesPage\\s*\\{\\s*\\}`),
        "services loader case must map to ServicesPage"
    );

    const search = loadLibrary(searchRel);
    const entries = search.entries.filter(entry => entry.page === "services");
    assert.ok(entries.length >= 12, `expected existing and new services search entries, found ${entries.length}`);
    for (const [label, pattern] of [
        ["battery status", /battery/i],
        ["weather service", /weather/i],
        ["live status", /live status/i],
        ["polling intervals", /polling|media update|resource poll|network rescan/i],
        ["media update interval", /media update|mediaUpdateInterval/i],
        ["resource poll interval", /resource poll|resources\.intervalMs|intervalMs/i],
        ["network rescan interval", /network rescan|networkRescanInterval/i],
        ["lyrics backend", /lyrics backend|lyricsBackend/i],
        ["default player", /default player|defaultPlayer/i],
        ["player aliases", /player aliases|playerAliases/i],
        ["lyrics directory", /lyrics directory|lyricsDir/i],
        ["audio increment", /audio increment|audioIncrement/i],
        ["brightness increment", /brightness increment|brightnessIncrement/i],
        ["max volume", /max(?:imum)? volume|maxVolume/i],
        ["visualiser bars", /visualiser bars|visualiserBars/i],
        ["unwired service keys", /smartScheme|sensorUnits|gpuType|not wired/i]
    ]) {
        assert.ok(
            entries.some(entry => pattern.test(entry.title + " " + entry.description + " " + entry.keywords)),
            `no services search entry covers ${label}`
        );
    }

    for (const query of [
        "services", "polling", "media update", "resource poll", "network rescan",
        "lyrics backend", "default player", "player aliases", "lyrics directory",
        "audio increment", "brightness increment", "max volume", "visualiser bars"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "services"), `search '${query}' has no services result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("services controls exist in defaults and are global-only according to ScreenConfig", () => {
    const defaults = loadLibrary(defaultsRel);
    const screenConfig = loadLibrary(screenConfigRel);
    const hasPath = (obj, dotted) => dotted.split(".").every(part => {
        if (obj === null || typeof obj !== "object" || !(part in obj))
            return false;
        obj = obj[part];
        return true;
    });

    for (const key of controlPaths) {
        assert.ok(hasPath(defaults, key), `SettingsDefaults missing ${key}`);
        assert.equal(screenConfig.isGlobalOnly(key), true, `${key} must be global-only`);
        assert.equal(screenConfig.isObjectPath(key), false, `${key} must be a leaf path`);
    }
    assert.ok(Array.isArray(defaults.services.playerAliases) && defaults.services.playerAliases.length > 0);

    const lyrics = loadQmlLibrary(path.join(root, lyricsFilesRel), ["backendOrder"]);
    assert.deepEqual(lyrics.backendOrder("auto"), ["local", "lrclib", "netease"]);
    assert.deepEqual(lyrics.backendOrder("local"), ["local", "lrclib", "netease"]);
    assert.deepEqual(lyrics.backendOrder("lrclib"), ["lrclib", "netease", "local"]);
    assert.deepEqual(lyrics.backendOrder("netease"), ["netease", "local", "lrclib"]);
});

test("ServicesPage mounts the cards in order, keeps optional services and live status, and resets in one deep-cloned batch", () => {
    assert.ok(fs.existsSync(path.join(root, pageRel)), `${pageRel} should exist`);
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${pageRel}: missing ${imp} import`);
    assert.match(src, /^import "services"\s*$/m);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assert.doesNotMatch(src, /SettingsScope\.config\b/, "ServicesPage is global-only");
    assert.doesNotMatch(src, /property\s+var\s+cfg\b/, "ServicesPage must bind global Config directly");

    const cards = ["ServicesPollingCard", "ServicesMediaCard", "ServicesInputCard", "ServicesTuningCard"];
    for (const card of cards)
        assert.match(src, new RegExp(`\\b${card}\\s*\\{[^}]*Layout\\.fillWidth:\\s*true`), `missing ${card}`);
    for (let i = 1; i < cards.length; i++)
        assert.ok(src.indexOf(cards[i - 1]) < src.indexOf(cards[i]), `${cards[i - 1]} must precede ${cards[i]}`);
    assert.ok(src.indexOf("Optional services") < src.indexOf(cards[0]), "Optional services card must stay before the expanded cards");
    assert.ok(src.indexOf(cards[cards.length - 1]) < src.indexOf("Live status"), "Live status card must stay after the expanded cards");

    assert.match(src, /title:\s*"Optional services"/);
    const batteryRow = rowBlock(src, "Battery status");
    findComponentBlock(batteryRow, "M3Switch", /checked:\s*Config\.services\.battery\b/, "battery switch");
    assert.match(batteryRow, /onToggled:\s*checked\s*=>\s*Config\.services\.battery\s*=\s*checked/);
    const weatherRow = rowBlock(src, "Weather service");
    findComponentBlock(weatherRow, "M3Switch", /checked:\s*Config\.services\.weather\b/, "weather switch");
    assert.match(weatherRow, /onToggled:\s*checked\s*=>\s*Config\.services\.weather\s*=\s*checked/);

    assert.match(src, /title:\s*"Live status"/);
    assert.match(src, /property\s+var\s+statusItems\s*:\s*\[/);
    for (const label of ["Wi-Fi", "Bluetooth", "Audio", "Brightness", "Battery", "Notifications"])
        assert.match(src, new RegExp(`label:\\s*"${escapeRegex(label)}"`), `Live status missing ${label}`);
    for (const expression of [
        /icon:\s*Network\.icon/,
        /icon:\s*Bluetooth\.icon/,
        /icon:\s*Audio\.icon/,
        /icon:\s*"brightness_6"/,
        /icon:\s*Battery\.icon/,
        /icon:\s*"notifications"/,
        /Notifs\.count\s*\+\s*" stored"/
    ]) {
        assert.match(src, expression, `Live status missing existing value binding ${expression}`);
    }
    assert.match(src, /model:\s*root\.statusItems/);
    const statusDelegate = findComponentBlock(src, "SettingRow", /required\s+property\s+var\s+modelData/, "live status delegate");
    assert.match(statusDelegate, /label:\s*modelData\.label\b/);
    assert.match(statusDelegate, /icon:\s*modelData\.icon\b/);
    findComponentBlock(statusDelegate, "Text", /text:\s*modelData\.value\b/, "live status value text");

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/, "resetPage must complete synchronously");
    assert.doesNotMatch(src, /\bTimer\s*\{/, "ServicesPage must not own a reset Timer");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.services\s*\)\s*\)/, "resetPage must deep-clone services defaults");
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.dashboard\s*\)\s*\)/, "resetPage must deep-clone dashboard defaults");
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.nexus\s*\)\s*\)/, "resetPage must deep-clone nexus defaults");
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.services\.playerAliases\s*\)\s*\)/, "resetPage must deep-clone player aliases");

    for (const key of [
        "services.weather",
        "services.battery",
        "services.lyricsBackend",
        "services.defaultPlayer",
        "services.audioIncrement",
        "services.brightnessIncrement",
        "services.maxVolume",
        "services.visualiserBars",
        "dashboard.mediaUpdateInterval",
        "dashboard.resources.intervalMs",
        "nexus.networkRescanInterval"
    ]) {
        const escaped = key.split(".").map(escapeRegex).join("\\.");
        const leaf = escapeRegex(key.split(".").pop());
        assert.match(
            resetBody,
            new RegExp(`Config\\.${escaped}\\s*=\\s*\\w+(?:\\.\\w+)*\\.${leaf}\\s*;`),
            `resetPage missing ${key}`
        );
    }
    assert.match(resetBody, /Config\.services\.playerAliases\s*=\s*playerAliases\s*;/, "resetPage must restore cloned player aliases");
    assert.match(resetBody, /Config\.paths\.lyricsDir\s*=\s*Defaults\.paths\.lyricsDir\s*;/);
    assert.doesNotMatch(resetBody, /Config\.services\.(?:weatherLocation|weatherUnits|sensorUnits|dataUnits|clockFormat|gpuType|smartScheme)\b/, "resetPage must not reset unrelated service keys");
});

test("ServicesPollingCard binds all three polling intervals with exact ranges, rounding guards and consumer descriptions", () => {
    const src = read(pollingRel);
    assertCardShell(src, pollingRel, "Polling intervals");

    const mediaRow = rowBlock(src, "Media update interval");
    assert.match(mediaRow, /media\/lyrics|media.*lyrics/i);
    assert.match(mediaRow, /playback/i);
    assert.match(mediaRow, /millisecond/i);
    assert.match(mediaRow, /SettingsSlider\s*\{/);
    assertSliderBlock(mediaRow, "dashboard.mediaUpdateInterval", 100, 2000, 50);
    assert.match(mediaRow, /Math\.round\(Number\(value\)\)/);
    assert.match(mediaRow, /isFinite\(next\)/);
    assert.match(mediaRow, /Config\.dashboard\.mediaUpdateInterval\s*=\s*next/);
    assert.match(mediaRow, /next\s*<=\s*2000/);

    const resourcesRow = rowBlock(src, "Resource poll interval");
    for (const term of [/CPU/i, /GPU/i, /RAM/i, /sampl|sampled/i, /millisecond/i])
        assert.match(resourcesRow, term);
    assert.match(resourcesRow, /SettingsSlider\s*\{/);
    assertSliderBlock(resourcesRow, "dashboard.resources.intervalMs", 500, 10000, 100);
    assert.match(resourcesRow, /Math\.round\(Number\(value\)\)/);
    assert.match(resourcesRow, /isFinite\(next\)/);
    assert.match(resourcesRow, /Config\.dashboard\.resources\.intervalMs\s*=\s*next/);
    assert.match(resourcesRow, /next\s*<=\s*10000/);

    const rescanRow = rowBlock(src, "Network rescan interval");
    for (const term of [/Nexus/i, /Wi-Fi|network/i, /rescan/i, /millisecond/i])
        assert.match(rescanRow, term);
    assert.match(rescanRow, /SettingsSlider\s*\{/);
    assertSliderBlock(rescanRow, "nexus.networkRescanInterval", 5000, 120000, 1000);
    assert.match(rescanRow, /Math\.round\(Number\(value\)\)/);
    assert.match(rescanRow, /isFinite\(next\)/);
    assert.match(rescanRow, /Config\.nexus\.networkRescanInterval\s*=\s*next/);
    assert.match(rescanRow, /next\s*<=\s*120000/);
});

test("ServicesMediaCard binds lyrics backend, default player, player aliases editor and lyrics directory", () => {
    const src = read(mediaRel);
    assertCardShell(src, mediaRel, "Media & lyrics");
    assert.match(src, /^import qs\.modules\.settings\.editors\s*$/m, "media card should import editors");

    const options = optionsValues(src, "lyricsBackendOptions");
    assert.deepEqual(options.map(option => option.value), ["auto", "local", "lrclib", "netease"]);
    const lyrics = loadQmlLibrary(path.join(root, lyricsFilesRel), ["backendOrder"]);
    for (const option of options) {
        assert.ok(typeof option.label === "string" && option.label.length > 0, `${option.value}: missing label`);
        const label = option.label.toLowerCase();
        const chain = lyrics.backendOrder(option.value);
        const positions = chain.map(name => label.indexOf(name));
        assert.ok(positions.every(position => position >= 0), `${option.value}: label must name all backends ${chain.join(", ")}`);
        assert.ok(
            positions[0] < positions[1] && positions[1] < positions[2],
            `${option.value}: label must show fallback chain ${chain.join(" -> ")}`
        );
    }

    const backendRow = rowBlock(src, "Lyrics backend");
    assert.match(backendRow, /fallback|fall back|tried in order/i);
    for (const term of [/local/i, /LRCLIB/i, /NetEase/i])
        assert.match(backendRow, term);
    const backendDropdown = findComponentBlock(backendRow, "SettingDropdown", /current:\s*Config\.services\.lyricsBackend\b/, "lyrics backend dropdown");
    assert.match(backendDropdown, /options:\s*root\.lyricsBackendOptions\b/);
    assert.match(backendDropdown, /onSelected:\s*\w+\s*=>\s*Config\.services\.lyricsBackend\s*=\s*\w+/);

    const playerRow = rowBlock(src, "Default player");
    assert.match(playerRow, /identity/i);
    assert.match(playerRow, /alias/i);
    assert.match(playerRow, /nothing is currently playing|when nothing is playing/i);
    assert.match(playerRow, /empty/i);
    assert.match(playerRow, /falls? back|fallback/i);
    const playerField = findComponentBlock(playerRow, "SettingTextField", /text:\s*Config\.services\.defaultPlayer\b/, "default player field");
    assert.match(playerField, /onEdited:\s*value\s*=>\s*Config\.services\.defaultPlayer\s*=\s*value/);

    const aliasesRow = rowBlock(src, "Player aliases");
    assert.match(aliasesRow, /from/i);
    assert.match(aliasesRow, /to/i);
    assert.match(aliasesRow, /MPRIS/i);
    const editor = findComponentBlock(aliasesRow, "PlayerAliasesEditor", /value:\s*Config\.services\.playerAliases\b/, "player aliases editor");
    assert.match(editor, /onEdited:\s*list\s*=>\s*Config\.services\.playerAliases\s*=\s*list/);

    const dirRow = rowBlock(src, "Lyrics directory");
    assert.match(dirRow, /empty/i);
    assert.match(dirRow, /fall ?back|skip/i);
    assert.match(dirRow, /~\//);
    const dirField = findComponentBlock(dirRow, "SettingTextField", /text:\s*Config\.paths\.lyricsDir\b/, "lyrics directory field");
    assert.match(dirField, /onEdited:\s*value\s*=>\s*Config\.paths\.lyricsDir\s*=\s*value/);
});

test("normalizePlayerAliases preserves extra fields, clones deeply, keeps partial rows and handles malformed input", () => {
    const normalize = loadQmlLibrary(path.join(root, editorsRel), ["normalizePlayerAliases"]).normalizePlayerAliases;

    const input = [{
        from: "com.github.th_ch.youtube_music",
        to: "YT Music",
        extra: { nested: [1, { x: 2 }] },
        enabled: false
    }];
    const out = normalize(input);
    assert.deepEqual(out, [{
        from: "com.github.th_ch.youtube_music",
        to: "YT Music",
        extra: { nested: [1, { x: 2 }] },
        enabled: false
    }]);
    assert.deepEqual(Object.keys(out[0]), ["from", "to", "extra", "enabled"]);
    assert.notStrictEqual(out, input);
    assert.notStrictEqual(out[0], input[0]);
    assert.notStrictEqual(out[0].extra, input[0].extra);
    assert.notStrictEqual(out[0].extra.nested, input[0].extra.nested);
    out[0].to = "Changed";
    out[0].extra.nested.push("mutated");
    assert.equal(input[0].to, "YT Music");
    assert.deepEqual(input[0].extra.nested, [1, { x: 2 }]);

    const again = normalize(input);
    assert.deepEqual(again[0], {
        from: "com.github.th_ch.youtube_music",
        to: "YT Music",
        extra: { nested: [1, { x: 2 }] },
        enabled: false
    });
    assert.notStrictEqual(again, out);
    assert.notStrictEqual(again[0], out[0]);

    assert.deepEqual(normalize([{ from: 5, to: null }, { from: undefined, to: false }]), [
        { from: "5", to: "" },
        { from: "", to: "false" }
    ]);
    assert.deepEqual(normalize([null, undefined, "not-an-object", 3, [], { from: "only" }]), [
        { from: "", to: "" },
        { from: "", to: "" },
        { from: "", to: "" },
        { from: "", to: "" },
        { from: "", to: "" },
        { from: "only", to: "" }
    ]);
    assert.deepEqual(normalize([{ from: "", to: "" }, { from: "partial", to: "" }]), [
        { from: "", to: "" },
        { from: "partial", to: "" }
    ], "empty and partial rows must be kept");

    for (const bad of [null, undefined, "x", 42, {}]) {
        const result = normalize(bad);
        assert.deepEqual(result, []);
        assert.ok(Array.isArray(result));
    }
    const emptyInput = [];
    const emptyOut = normalize(emptyInput);
    assert.deepEqual(emptyOut, []);
    assert.notStrictEqual(emptyOut, emptyInput);
    assert.deepEqual(normalize({ values: [{ from: "a", to: "b" }] }), [{ from: "a", to: "b" }]);
});

test("PlayerAliasesEditor exposes value/edited contract, drafts, add/remove and never mutates value", () => {
    assert.ok(fs.existsSync(path.join(root, editorRel)), `${editorRel} should exist`);
    const src = read(editorRel);
    assert.ok(lineCount(src) <= 300, `${editorRel}: ${lineCount(src)} lines`);

    for (const imp of [
        "QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components",
        "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"
    ])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${editorRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s*as\s+Editors/);

    assert.match(src, /property\s+var\s+value\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+var\s+rows\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+bool\s+interactive\s*:\s*true/);
    assert.match(src, /signal\s+edited\s*\(\s*var\s+list\s*\)/);
    assert.match(src, /Editors\.asArray\(/);
    assert.match(src, /Editors\.normalizePlayerAliases\(/);

    const addDefaultsStart = src.indexOf("addDefaults");
    assert.ok(addDefaultsStart >= 0, "missing addDefaults");
    const addDefaults = blockAfter(src, addDefaultsStart + "addDefaults".length);
    assert.match(addDefaults, /from:\s*""/);
    assert.match(addDefaults, /to:\s*""/);

    const syncBody = functionBody(src, "function syncFromValue(");
    assert.match(syncBody, /Editors\.normalizePlayerAliases\(Editors\.asArray\(root\.value\)\)/);
    assert.match(syncBody, /JSON\.stringify\(next\)/);
    assert.match(syncBody, /JSON\.stringify\(root\.rows\)/);
    assert.match(syncBody, /root\.rows\s*=\s*next/);
    assert.match(src, /onValueChanged\s*:[\s\S]{0,140}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
    assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,120}syncFromValue/);

    const cloneBody = functionBody(src, "function cloneRows(");
    assert.match(cloneBody, /Editors\.normalizePlayerAliases\(root\.rows\)/);
    const commitBody = functionBody(src, "function commit(");
    assert.match(commitBody, /edited\(/);
    assert.match(commitBody, /Editors\.normalizePlayerAliases\(root\.rows\)/);

    const setFieldBody = functionBody(src, "function setField(");
    assert.match(setFieldBody, /if\s*\(\s*!root\.interactive/);
    assert.match(setFieldBody, /if\s*\(\s*field\s*!==\s*"from"\s*&&\s*field\s*!==\s*"to"\s*\)/);
    assert.match(setFieldBody, /root\.rows\[index\]\[field\]\s*=/);
    assert.match(setFieldBody, /root\.commit\(\)/);

    const addBody = functionBody(src, "function addRow(");
    assert.match(addBody, /cloneRows\(\)/);
    assert.match(addBody, /push\(/);
    assert.match(addBody, /addDefaults/);
    assert.match(addBody, /root\.commit\(\)/);

    const removeBody = functionBody(src, "function removeRow(");
    assert.match(removeBody, /cloneRows\(\)/);
    assert.match(removeBody, /splice\(/);
    assert.match(removeBody, /root\.commit\(\)/);

    assert.match(src, /Repeater\s*\{[\s\S]{0,140}model:\s*root\.rows\b/);
    assert.match(src, /required\s+property\s+var\s+modelData/);
    assert.match(src, /required\s+property\s+int\s+index/);
    for (const draft of ["fromDraft", "toDraft"]) {
        assert.match(src, new RegExp(`property\\s+string\\s+${draft}:`), `missing ${draft}`);
        assert.match(src, new RegExp(`text:\\s*\\w+\\.${draft}\\b`), `missing field using ${draft}`);
    }
    for (const field of ["from", "to"]) {
        const draft = field + "Draft";
        const block = findComponentBlock(src, "SettingTextField", new RegExp(`text:\\s*\\w+\\.${draft}\\b`), `${field} field`);
        assert.match(
            block,
            new RegExp(`onEdited:[^\\n]*\\.${draft}\\s*=\\s*value[^\\n]*root\\.setField\\([^,]+\\.index,\\s*"${field}",\\s*value\\)`),
            `${field} field must update its draft and commit the field`
        );
    }
    const removeButton = findComponentBlock(src, "IconButton", /onClicked:[^\n]*removeRow\(/, "remove alias button");
    assert.match(removeButton, /icon:\s*"(?:close|delete)"/);
    const addButton = findComponentBlock(src, "PillButton", /onClicked:[^\n]*addRow\(\)/, "add alias button");
    assert.match(addButton, /text:\s*"[^"]+"/);
    assert.match(addButton, /icon:\s*"add"/);

    assert.doesNotMatch(src, /\broot\.value\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
    assert.doesNotMatch(src, /\broot\.value\s*\[[^\]]+\]\s*=/);
    assert.doesNotMatch(src, /\bvalue\.push\s*\(/);
});

test("ServicesInputCard uses percent steppers and stores guarded fractions", () => {
    const src = read(inputRel);
    assertCardShell(src, inputRel, "Input increments");

    const audioRow = rowBlock(src, "Audio volume step");
    assert.match(audioRow, /percent|percentage/i);
    assert.match(audioRow, /OSD|volume/i);
    assert.match(audioRow, /SettingStepper\s*\{/);
    const audioStepper = blockAfter(audioRow, audioRow.indexOf("SettingStepper"));
    assertStepperBlock(audioStepper, 1, 50, 1, 0, "%");
    assert.match(audioStepper, /value:\s*Math\.round\(\(Number\(Config\.services\.audioIncrement\) \|\| 0\) \* 100\)/);
    assert.match(audioStepper, /onChanged:\s*value\s*=>\s*\{[\s\S]*?Math\.round\(Number\(value\)\)[\s\S]*?isFinite\(percent\)[\s\S]*?Config\.services\.audioIncrement\s*=\s*percent\s*\/\s*100/);
    assert.match(audioStepper, /percent\s*<=\s*50/);

    const brightnessRow = rowBlock(src, "Brightness step");
    assert.match(brightnessRow, /percent|percentage/i);
    assert.match(brightnessRow, /OSD|brightness/i);
    assert.match(brightnessRow, /SettingStepper\s*\{/);
    const brightnessStepper = blockAfter(brightnessRow, brightnessRow.indexOf("SettingStepper"));
    assertStepperBlock(brightnessStepper, 1, 50, 1, 0, "%");
    assert.match(brightnessStepper, /value:\s*Math\.round\(\(Number\(Config\.services\.brightnessIncrement\) \|\| 0\) \* 100\)/);
    assert.match(brightnessStepper, /onChanged:\s*value\s*=>\s*\{[\s\S]*?Math\.round\(Number\(value\)\)[\s\S]*?isFinite\(percent\)[\s\S]*?Config\.services\.brightnessIncrement\s*=\s*percent\s*\/\s*100/);
    assert.match(brightnessStepper, /percent\s*<=\s*50/);

    const maxRow = rowBlock(src, "Maximum volume");
    assert.match(maxRow, /percent|percentage/i);
    assert.match(maxRow, /OSD|boost|100%/i);
    assert.match(maxRow, /SettingStepper\s*\{/);
    const maxStepper = blockAfter(maxRow, maxRow.indexOf("SettingStepper"));
    assertStepperBlock(maxStepper, 50, 200, 5, 0, "%");
    assert.match(maxStepper, /value:\s*Math\.round\(\(Number\(Config\.services\.maxVolume\) \|\| 0\) \* 100\)/);
    assert.match(maxStepper, /onChanged:\s*value\s*=>\s*\{[\s\S]*?Math\.round\(Number\(value\)\)[\s\S]*?isFinite\(percent\)[\s\S]*?Config\.services\.maxVolume\s*=\s*percent\s*\/\s*100/);
    assert.match(maxStepper, /percent\s*<=\s*200/);
});

test("ServicesTuningCard exposes visualiser bars and documents unwired keys without active controls", () => {
    const src = read(tuningRel);
    assertCardShell(src, tuningRel, "Service tuning");

    const barsRow = rowBlock(src, "Visualiser bars");
    assert.match(barsRow, /visualiser|bars/i);
    assert.match(barsRow, /SettingStepper\s*\{/);
    const barsStepper = blockAfter(barsRow, barsRow.indexOf("SettingStepper"));
    assertStepperBlock(barsStepper, 10, 120, 2, 0, "");
    assert.match(barsStepper, /value:[\s\S]*?Config\.services\.visualiserBars\b/);
    assert.match(barsStepper, /isFinite\(bars\)/);
    assert.match(barsStepper, /Config\.services\.visualiserBars\s*=\s*bars/);
    assert.match(barsStepper, /bars\s*>=\s*10/);
    assert.match(barsStepper, /bars\s*<=\s*120/);

    for (const key of ["smartScheme", "sensorUnits", "gpuType"]) {
        assert.match(src, new RegExp(key), `unwired note should mention ${key}`);
        assert.doesNotMatch(src, new RegExp(`Config\\.services\\.${key}\\b`), `${key} must not be bound to Config`);
        assert.doesNotMatch(src, new RegExp(`value:[^\\n]*${key}\\b`), `${key} must not be an active control value`);
        assert.doesNotMatch(src, new RegExp(`on(?:Edited|Selected|Toggled|Changed):[^\\n]*${key}\\b`), `${key} must not have an active handler`);
        assert.doesNotMatch(src, new RegExp(`scopePath:[^\\n]*${key}\\b`), `${key} must not have a scope row`);
        assert.doesNotMatch(src, new RegExp(`(?:property\\s+var|readonly\\s+property\\s+var)\\s+\\w*${key}\\b`), `${key} must not be a property`);
    }
    assert.match(src, /not wired|unwired/i);
    assert.match(src, /not exposed|intentionally not exposed/i);
    assert.match(src, /services\.weatherLocation/);
    assert.match(src, /Dashboard/);
    assert.match(src, /weather units/i);
    assert.match(src, /Language(?:\s*&\s*Region)?/);
});

test("all services page production files stay within 300 lines", () => {
    for (const rel of [pageRel, ...cardRels, editorRel, pagesRel, searchRel, editorsRel]) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const lines = lineCount(read(rel));
        assert.ok(lines <= 300, `${rel}: ${lines} lines`);
    }
});
