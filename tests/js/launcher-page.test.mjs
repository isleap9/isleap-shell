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
const screenConfigRel = "quickshell/config/ScreenConfig.js";
const pageRel = "quickshell/modules/settings/pages/LauncherPage.qml";
const cardsDir = "quickshell/modules/settings/pages/launcher";
const openingRel = `${cardsDir}/LauncherOpeningCard.qml`;
const resultsRel = `${cardsDir}/LauncherResultsCard.qml`;
const appLibraryRel = `${cardsDir}/LauncherAppLibraryCard.qml`;
const prefixesRel = `${cardsDir}/LauncherPrefixesCard.qml`;
const actionsRel = `${cardsDir}/LauncherActionsCard.qml`;
const wallpaperRel = `${cardsDir}/LauncherWallpaperCard.qml`;
const cardRels = [openingRel, resultsRel, appLibraryRel, prefixesRel, actionsRel, wallpaperRel];
const allRels = [pageRel, ...cardRels];

const scopedKeys = [
    "maxResults",
    "showChips",
    "enabled",
    "showOnHover",
    "dragThreshold",
    "wallpapers.columns",
    "wallpapers.rows",
    "wallpapers.aspect",
    "wallpapers.showPalettePreview"
];

const globalOnlyKeys = [
    "specialPrefix",
    "enableDangerousActions",
    "vimKeybinds",
    "favouriteApps",
    "hiddenApps",
    "prefixes.actions",
    "prefixes.calc",
    "prefixes.emoji",
    "useFuzzy.apps",
    "useFuzzy.actions",
    "useFuzzy.schemes",
    "useFuzzy.variants",
    "useFuzzy.wallpapers",
    "actions",
    "wallpapers.dir"
];

const cardKeys = [...scopedKeys, ...globalOnlyKeys];
const resetKeys = [...cardKeys, "actions"];
const fuzzyKeys = ["apps", "actions", "schemes", "variants", "wallpapers"];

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

function optionsValues(src, propertyName) {
    return vm.runInNewContext("[" + bracketAfter(src, `property var ${propertyName}`) + "]", {});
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

test("catalog registers launcher as a per-screen Features page with behaviour and app library keywords", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);
    const page = catalog.find(entry => entry.id === "launcher");

    assert.ok(page, "catalog missing launcher page");
    assert.equal(page.perScreen, true);
    assert.equal(page.section, "Features");
    assert.equal(page.implemented, true);
    assert.notEqual(page.resettable, false);
    assert.ok(ids.indexOf("launcher") > ids.indexOf("session"), "launcher must come after session");
    assert.ok(ids.indexOf("launcher") < ids.indexOf("dashboard"), "launcher must come before dashboard");

    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof page[field] === "string" && page[field].length > 0, `launcher: ${field} must not be empty`);
    assert.match(page.subtitle, /behaviou?r/i);
    assert.match(page.subtitle, /library|fuzzy|wallpaper/i);
    for (const pattern of [
        /enabled/i,
        /show on hover|showOnHover/i,
        /drag threshold|dragThreshold/i,
        /vim/i,
        /special prefix|specialPrefix/i,
        /dangerous actions|enableDangerousActions/i,
        /favourite|favorite/i,
        /hidden apps|hiddenApps/i,
        /fuzzy/i
    ]) {
        assert.match(page.keywords, pattern);
    }
});

test("loader maps launcher to LauncherPage and search indexes new and existing controls", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);
    const loader = read(loaderRel);

    const match = /case\s+"launcher":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing launcher case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*LauncherPage\\s*\\{\\s*\\}`),
        "launcher loader case must map to LauncherPage"
    );

    const entries = search.entries.filter(entry => entry.page === "launcher");
    assert.ok(entries.length >= 14, `expected existing and new launcher search entries, found ${entries.length}`);
    for (const [label, pattern] of [
        ["enabled", /enabled/i],
        ["show on hover", /show on hover|showOnHover/i],
        ["drag threshold", /drag threshold|dragThreshold/i],
        ["vim keybinds", /vim/i],
        ["special prefix", /special prefix|specialPrefix/i],
        ["dangerous actions", /dangerous/i],
        ["favourite apps", /favourit|favorit/i],
        ["hidden apps", /hidden/i],
        ["fuzzy search", /fuzzy/i],
        ["results", /result/i],
        ["filter chips", /chip/i],
        ["prefixes", /prefix/i],
        ["wallpapers", /wallpaper/i]
    ]) {
        assert.ok(
            entries.some(entry => pattern.test(entry.title + " " + entry.description + " " + entry.keywords)),
            `no launcher search entry covers ${label}`
        );
    }

    for (const query of [
        "launcher", "enabled", "show on hover", "drag threshold", "vim",
        "special prefix", "dangerous actions", "favourite apps", "hidden apps",
        "fuzzy search", "filter chips", "wallpaper folder", "maximum results"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "launcher"), `search '${query}' has no launcher result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("launcher defaults and screen scope classification cover every live key", () => {
    const defaults = loadLibrary(defaultsRel).launcher;
    const screenConfig = loadLibrary(screenConfigRel);

    assert.equal(defaults.maxResults, 4);
    assert.equal(defaults.showChips, true);
    assert.equal(defaults.enabled, true);
    assert.equal(defaults.showOnHover, false);
    assert.equal(defaults.specialPrefix, "@");
    assert.equal(defaults.enableDangerousActions, false);
    assert.equal(defaults.dragThreshold, 50);
    assert.equal(defaults.vimKeybinds, false);
    assert.deepEqual(defaults.favouriteApps, []);
    assert.deepEqual(defaults.hiddenApps, []);
    assert.deepEqual(defaults.prefixes, { actions: ">", calc: "=", emoji: ":" });
    assert.deepEqual(defaults.useFuzzy, {
        apps: false, actions: false, schemes: false, variants: false, wallpapers: false
    });
    assert.deepEqual(defaults.actions, []);
    assert.equal(defaults.wallpapers.dir, "~/Pictures/walls");
    assert.equal(defaults.wallpapers.columns, 4);
    assert.equal(defaults.wallpapers.rows, 2);
    assert.equal(defaults.wallpapers.aspect, "16:10");
    assert.equal(defaults.wallpapers.showPalettePreview, true);

    for (const key of globalOnlyKeys) {
        const scopePath = `launcher.${key}`;
        assert.equal(screenConfig.isGlobalOnly(scopePath), true, `${scopePath} must be global-only`);
        assert.equal(screenConfig.isObjectPath(scopePath), false, `${scopePath} must be a leaf path`);
    }
    for (const key of scopedKeys) {
        const scopePath = `launcher.${key}`;
        assert.equal(screenConfig.isGlobalOnly(scopePath), false, `${scopePath} must be per-monitor`);
        assert.equal(screenConfig.isObjectPath(scopePath), false, `${scopePath} must be a leaf path`);
    }
});

test("LauncherPage mounts the six cards, keeps FilePicker wiring and resets launcher defaults atomically", () => {
    assert.ok(fs.existsSync(path.join(root, pageRel)), `${pageRel} should exist`);
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${pageRel}: missing ${imp} import`);
    assert.match(src, /^import "launcher"\s*$/m);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    for (const card of ["LauncherOpeningCard", "LauncherResultsCard", "LauncherAppLibraryCard", "LauncherPrefixesCard", "LauncherActionsCard", "LauncherWallpaperCard"])
        assert.match(src, new RegExp(`\\b${card}\\s*\\{[^}]*Layout\\.fillWidth:\\s*true`), `missing ${card}`);
    assert.ok(src.indexOf("LauncherPrefixesCard") < src.indexOf("LauncherActionsCard"), "LauncherActionsCard should follow LauncherPrefixesCard");
    assert.ok(src.indexOf("LauncherActionsCard") < src.indexOf("LauncherWallpaperCard"), "LauncherActionsCard should precede LauncherWallpaperCard");

    assert.match(src, /FilePicker\s*\{/);
    assert.match(src, /title:\s*"Choose wallpaper folder"/);
    assert.match(src, /folderMode:\s*true/);
    assert.match(src, /filterLabel:\s*"Folder"/);
    const acceptedStart = src.indexOf("onAccepted: path =>");
    assert.ok(acceptedStart >= 0, "FilePicker onAccepted handler missing");
    const acceptedBody = blockAfter(src, acceptedStart);
    assert.match(acceptedBody, /Config\.launcher\.wallpapers\.dir\s*=\s*path/);
    assert.match(acceptedBody, /Wallpapers\.refresh\(\)/);
    assert.doesNotMatch(acceptedBody, /\bcfg\./, "wallpapers.dir is global-only");
    assert.match(src, /onChooseFolderRequested:\s*folderDialog\.open\(\)/);

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.doesNotMatch(resetBody, /Config\.launcher\s*=/);
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.launcher\s*\)\s*\)/, "resetPage must deep-clone defaults");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/, "resetPage must complete synchronously");
    assert.doesNotMatch(src, /\bTimer\s*\{/, "LauncherPage must not own a reset Timer");
    assert.doesNotMatch(resetBody, /\bmaxWallpapers\b/, "inert maxWallpapers must not be reset");

    for (const key of resetKeys) {
        const escaped = key.split(".").map(escapeRegex).join("\\.");
        assert.match(
            resetBody,
            new RegExp(`Config\\.launcher\\.${escaped}\\s*=\\s*defaults\\.${escaped}\\s*;`),
            `resetPage missing launcher.${key}`
        );
    }
    assert.match(resetBody, /Wallpapers\.refresh\(\)/);
});

test("LauncherResultsCard binds maxResults and filter chips through cfg", () => {
    assert.ok(fs.existsSync(path.join(root, resultsRel)), `${resultsRel} should exist`);
    const src = read(resultsRel);
    assert.ok(lineCount(src) <= 300, `${resultsRel}: ${lineCount(src)} lines`);
    assertCardImports(src, resultsRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.doesNotMatch(src, /Config\.launcher\./, "results card must not bind global Config directly");
    assert.match(src, /title:\s*"Results"/);

    const maxRow = rowBlock(src, "launcher.maxResults");
    assert.match(maxRow, /"Maximum results"/);
    assertSliderRange(maxRow, "launcher.maxResults", 1, 8, 1);
    const slider = blockAfter(maxRow, maxRow.indexOf("SettingsSlider"));
    assert.match(slider, /value:\s*cfg\.launcher\.maxResults\b/);
    assert.match(slider, /decimals:\s*0\b/);
    assert.match(maxRow, /onMoved:\s*value\s*=>\s*cfg\.launcher\.maxResults\s*=\s*Math\.round\(value\)/);

    const chipsRow = rowBlock(src, "launcher.showChips");
    assert.match(chipsRow, /"Filter chips"/);
    findComponentBlock(chipsRow, "M3Switch", /checked:\s*cfg\.launcher\.showChips\b/, "filter chips switch");
    assert.match(chipsRow, /onToggled:\s*checked\s*=>\s*cfg\.launcher\.showChips\s*=\s*checked/);
});

test("LauncherOpeningCard binds opening rows via cfg and advanced rows to global Config", () => {
    assert.ok(fs.existsSync(path.join(root, openingRel)), `${openingRel} should exist`);
    const src = read(openingRel);
    assert.ok(lineCount(src) <= 300, `${openingRel}: ${lineCount(src)} lines`);
    assertCardImports(src, openingRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    for (const [key, prop] of [["enabled", "enabled"], ["showOnHover", "showOnHover"]]) {
        const scopePath = `launcher.${key}`;
        const row = rowBlock(src, scopePath);
        findComponentBlock(row, "M3Switch", new RegExp(`checked:\\s*cfg\\.launcher\\.${prop}\\b`), scopePath);
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*cfg\\.launcher\\.${prop}\\s*=\\s*checked`));
        assert.doesNotMatch(row, new RegExp(`Config\\.launcher\\.${prop}\\b`));
    }
    assert.match(rowBlock(src, "launcher.enabled"), /Enable launcher|Enable the launcher/i);

    const dragRow = rowBlock(src, "launcher.dragThreshold");
    assertSliderRange(dragRow, "launcher.dragThreshold", 0, 200, 5);
    const dragSlider = blockAfter(dragRow, dragRow.indexOf("SettingsSlider"));
    assert.match(dragSlider, /value:\s*cfg\.launcher\.dragThreshold\b/);
    assert.match(dragSlider, /suffix:\s*" px"/);
    assert.match(dragRow, /onMoved:\s*value\s*=>\s*cfg\.launcher\.dragThreshold\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(dragRow, /Config\.launcher\.dragThreshold\b/);

    const specialRow = rowBlock(src, "launcher.specialPrefix");
    assert.match(specialRow, /"Special prefix"/);
    const specialField = findComponentBlock(
        specialRow,
        "SettingTextField",
        /text:\s*Config\.launcher\.specialPrefix\b/,
        "special prefix field"
    );
    assert.match(specialField, /onEdited:\s*value\s*=>\s*Config\.launcher\.specialPrefix\s*=\s*value/);
    assert.doesNotMatch(specialRow, /\bcfg\.launcher\.specialPrefix\b/);

    const dangerousRow = rowBlock(src, "launcher.enableDangerousActions");
    assert.match(dangerousRow, /dangerous/i);
    findComponentBlock(
        dangerousRow,
        "M3Switch",
        /checked:\s*Config\.launcher\.enableDangerousActions\b/,
        "dangerous actions switch"
    );
    assert.match(dangerousRow, /onToggled:\s*checked\s*=>\s*Config\.launcher\.enableDangerousActions\s*=\s*checked/);
    assert.doesNotMatch(dangerousRow, /\bcfg\.launcher\.enableDangerousActions\b/);

    const vimRow = rowBlock(src, "launcher.vimKeybinds");
    assert.match(vimRow, /vim/i);
    findComponentBlock(vimRow, "M3Switch", /checked:\s*Config\.launcher\.vimKeybinds\b/, "vim keybinds switch");
    assert.match(vimRow, /onToggled:\s*checked\s*=>\s*Config\.launcher\.vimKeybinds\s*=\s*checked/);
    assert.doesNotMatch(vimRow, /\bcfg\.launcher\.vimKeybinds\b/);
});

test("LauncherAppLibraryCard edits favourites, hidden apps and five fuzzy switches on global Config", () => {
    assert.ok(fs.existsSync(path.join(root, appLibraryRel)), `${appLibraryRel} should exist`);
    const src = read(appLibraryRel);
    assert.ok(lineCount(src) <= 300, `${appLibraryRel}: ${lineCount(src)} lines`);
    assertCardImports(src, appLibraryRel);
    assert.match(src, /^import qs\.modules\.settings\.editors\s*$/m);
    assert.match(src, /global/i, "app library card should explain its rows are global-only");
    assert.doesNotMatch(src, /\bcfg\./, "app library card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "app library card is global-only");

    const favRow = rowBlock(src, "launcher.favouriteApps");
    assert.match(favRow, /"Favourite apps"/);
    const favEditor = findComponentBlock(favRow, "StringListEditor", /value:\s*Config\.launcher\.favouriteApps\b/, "favourite apps editor");
    assert.match(favEditor, /onEdited:\s*list\s*=>\s*Config\.launcher\.favouriteApps\s*=\s*list/);
    assert.match(favEditor, /placeholder:\s*"[^"]+"/);
    assert.match(favEditor, /addLabel:\s*"[^"]+"/);

    const hiddenRow = rowBlock(src, "launcher.hiddenApps");
    assert.match(hiddenRow, /"Hidden apps"/);
    const hiddenEditor = findComponentBlock(hiddenRow, "StringListEditor", /value:\s*Config\.launcher\.hiddenApps\b/, "hidden apps editor");
    assert.match(hiddenEditor, /onEdited:\s*list\s*=>\s*Config\.launcher\.hiddenApps\s*=\s*list/);

    for (const key of fuzzyKeys) {
        const scopePath = `launcher.useFuzzy.${key}`;
        const row = rowBlock(src, scopePath);
        findComponentBlock(row, "M3Switch", new RegExp(`checked:\\s*Config\\.launcher\\.useFuzzy\\.${key}\\b`), scopePath);
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*Config\\.launcher\\.useFuzzy\\.${key}\\s*=\\s*checked`));
        assert.doesNotMatch(row, new RegExp(`cfg\\.launcher\\.useFuzzy\\.${key}\\b`));
    }
});

test("LauncherPrefixesCard keeps prefix mode fields global-only on Config", () => {
    assert.ok(fs.existsSync(path.join(root, prefixesRel)), `${prefixesRel} should exist`);
    const src = read(prefixesRel);
    assert.ok(lineCount(src) <= 300, `${prefixesRel}: ${lineCount(src)} lines`);
    assertCardImports(src, prefixesRel);
    assert.match(src, /global/i, "prefixes card should explain its rows are global-only");
    assert.doesNotMatch(src, /\bcfg\./, "prefixes card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "prefixes card is global-only");
    assert.match(src, /title:\s*"Prefix modes"/);

    for (const [key, placeholder, label] of [
        ["actions", ">", "Actions prefix"],
        ["calc", "=", "Calculator prefix"],
        ["emoji", ":", "Emoji prefix"]
    ]) {
        const row = rowBlock(src, `launcher.prefixes.${key}`);
        assert.match(row, new RegExp(`"${escapeRegex(label)}"`));
        const field = findComponentBlock(
            row,
            "SettingTextField",
            new RegExp(`text:\\s*Config\\.launcher\\.prefixes\\.${key}\\b`),
            `prefixes.${key} field`
        );
        assert.match(field, /maximumLength:\s*1\b/);
        assert.match(field, new RegExp(`placeholderText:\\s*"${escapeRegex(placeholder)}"`));
        assert.match(field, new RegExp(`onEdited:\\s*value\\s*=>\\s*Config\\.launcher\\.prefixes\\.${key}\\s*=\\s*value`));
        assert.doesNotMatch(row, new RegExp(`cfg\\.launcher\\.prefixes\\.${key}\\b`));
    }
});

test("LauncherWallpaperCard keeps folder picker and scoped grid rows with dir global-only", () => {
    assert.ok(fs.existsSync(path.join(root, wallpaperRel)), `${wallpaperRel} should exist`);
    const src = read(wallpaperRel);
    assert.ok(lineCount(src) <= 300, `${wallpaperRel}: ${lineCount(src)} lines`);
    assertCardImports(src, wallpaperRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /signal\s+chooseFolderRequested\s*\(\)/);
    assert.match(src, /title:\s*"Wallpaper picker"/);
    assert.match(src, /subtitle:\s*"[^"]*Images shown in the launcher's Wallpapers chip/);

    const dirRow = rowBlock(src, "launcher.wallpapers.dir");
    assert.match(dirRow, /"Wallpaper folder"/);
    const dirField = findComponentBlock(
        dirRow,
        "SettingTextField",
        /text:\s*Config\.launcher\.wallpapers\.dir\b/,
        "wallpaper folder field"
    );
    assert.match(dirField, /onEdited:\s*value\s*=>\s*Config\.launcher\.wallpapers\.dir\s*=\s*value/);
    assert.doesNotMatch(dirRow, /\bcfg\.launcher\.wallpapers\.dir\b/);
    assert.match(dirRow, /text:\s*"Choose folder"/);
    assert.match(dirRow, /folder_open/);
    assert.match(dirRow, /onClicked:\s*root\.chooseFolderRequested\(\)/);
    assert.match(dirRow, /text:\s*"Refresh"/);
    assert.match(dirRow, /Wallpapers\.refresh\(\)/);

    const columnsRow = rowBlock(src, "launcher.wallpapers.columns");
    assert.match(columnsRow, /"Grid columns"/);
    assertSliderRange(columnsRow, "launcher.wallpapers.columns", 2, 6, 1);
    const columnsSlider = blockAfter(columnsRow, columnsRow.indexOf("SettingsSlider"));
    assert.match(columnsSlider, /value:\s*cfg\.launcher\.wallpapers\.columns\b/);
    assert.match(columnsRow, /onMoved:\s*value\s*=>\s*cfg\.launcher\.wallpapers\.columns\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(columnsRow, /Config\.launcher\.wallpapers\.columns\b/);

    const rowsRow = rowBlock(src, "launcher.wallpapers.rows");
    assert.match(rowsRow, /"Visible rows"/);
    assertSliderRange(rowsRow, "launcher.wallpapers.rows", 1, 4, 1);
    const rowsSlider = blockAfter(rowsRow, rowsRow.indexOf("SettingsSlider"));
    assert.match(rowsSlider, /value:\s*cfg\.launcher\.wallpapers\.rows\b/);
    assert.match(rowsRow, /onMoved:\s*value\s*=>\s*cfg\.launcher\.wallpapers\.rows\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(rowsRow, /Config\.launcher\.wallpapers\.rows\b/);

    const aspectOptions = optionsValues(src, "aspectOptions");
    assert.deepEqual(aspectOptions.map(option => option.value), ["16:10", "16:9", "4:3", "21:9", "1:1"]);
    for (const option of aspectOptions)
        assert.ok(typeof option.label === "string" && option.label.length > 0, "aspect option needs a label");
    const aspectRow = rowBlock(src, "launcher.wallpapers.aspect");
    assert.match(aspectRow, /"Card aspect ratio"/);
    const aspectDropdown = findComponentBlock(
        aspectRow,
        "SettingDropdown",
        /current:\s*cfg\.launcher\.wallpapers\.aspect\b/,
        "aspect dropdown"
    );
    assert.match(aspectDropdown, /options:\s*root\.aspectOptions\b/);
    assert.match(aspectRow, /onSelected:\s*\w+\s*=>\s*cfg\.launcher\.wallpapers\.aspect\s*=\s*\w+/);
    assert.doesNotMatch(aspectRow, /Config\.launcher\.wallpapers\.aspect\b/);

    const previewRow = rowBlock(src, "launcher.wallpapers.showPalettePreview");
    assert.match(previewRow, /"Palette preview"/);
    findComponentBlock(
        previewRow,
        "M3Switch",
        /checked:\s*cfg\.launcher\.wallpapers\.showPalettePreview\b/,
        "palette preview switch"
    );
    assert.match(previewRow, /onToggled:\s*checked\s*=>\s*cfg\.launcher\.wallpapers\.showPalettePreview\s*=\s*checked/);
    assert.doesNotMatch(previewRow, /Config\.launcher\.wallpapers\.showPalettePreview\b/);
});

test("cards cover every launcher key once with correct scope binding and stay within 300 lines", () => {
    const combined = cardRels.map(read).join("\n");

    for (const key of cardKeys) {
        const scopePath = `launcher.${key}`;
        assert.match(combined, new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`), `missing scopePath ${scopePath}`);
        assert.equal(
            (combined.match(new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`, "g")) || []).length,
            1,
            `duplicate scopePath ${scopePath}`
        );
    }

    for (const key of globalOnlyKeys) {
        const escaped = key.split(".").map(escapeRegex).join("\\.");
        assert.match(combined, new RegExp(`Config\\.launcher\\.${escaped}\\b`), `global-only key must bind Config: ${key}`);
        assert.doesNotMatch(combined, new RegExp(`cfg\\.launcher\\.${escaped}\\b`), `global-only key must not bind cfg: ${key}`);
    }
    for (const key of scopedKeys) {
        const escaped = key.split(".").map(escapeRegex).join("\\.");
        assert.match(combined, new RegExp(`cfg\\.launcher\\.${escaped}\\b`), `scoped key must bind cfg: ${key}`);
        assert.doesNotMatch(combined, new RegExp(`Config\\.launcher\\.${escaped}\\b`), `scoped key must not bind Config directly: ${key}`);
    }

    assert.doesNotMatch(combined, /\bmaxWallpapers\b/, "inert maxWallpapers must not be exposed");
    assert.doesNotMatch(read(pageRel), /\bmaxWallpapers\b/, "inert maxWallpapers must not be exposed");

    const files = [...allRels, pagesRel, searchRel];
    for (const rel of files) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
    }
});
