import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const pageRel = "quickshell/modules/settings/pages/UtilitiesPage.qml";
const cardsDir = "quickshell/modules/settings/pages/utilities";
const vpnCardRel = `${cardsDir}/UtilitiesVpnCard.qml`;
const gameCardRel = `${cardsDir}/UtilitiesGameModeCard.qml`;
const vpnEditorRel = "quickshell/modules/settings/editors/VpnProvidersEditor.qml";
const gameEditorRel = "quickshell/modules/settings/editors/GameModeOptionsEditor.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const editorsRel = "quickshell/modules/settings/SettingsEditors.js";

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

function assertImports(src, rel, imports) {
    for (const imp of imports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);
}

test("UtilitiesPage mounts VPN and game mode cards and resets their defaults in the global batch", () => {
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);

    for (const card of ["UtilitiesVpnCard", "UtilitiesGameModeCard"])
        assert.match(src, new RegExp(`\\b${card}\\s*\\{[^}]*Layout\\.fillWidth:\\s*true`), `missing ${card}`);

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./);
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.utilities\s*\)\s*\)/);
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/);
    for (const key of ["enabled", "selectedProvider", "providers"]) {
        assert.match(
            resetBody,
            new RegExp(`Config\\.utilities\\.vpn\\.${key}\\s*=\\s*utilities\\.vpn\\.${key}\\s*;`),
            `resetPage missing utilities.vpn.${key}`
        );
    }
    assert.match(resetBody, /Config\.utilities\.gameMode\.options\s*=\s*utilities\.gameMode\.options\s*;/);
});

test("UtilitiesVpnCard is global-only and binds enabled, selectedProvider and providers directly on Config", () => {
    assert.ok(fs.existsSync(path.join(root, vpnCardRel)), `${vpnCardRel} should exist`);
    const src = read(vpnCardRel);
    assert.ok(lineCount(src) <= 300, `${vpnCardRel}: ${lineCount(src)} lines`);

    assertImports(src, vpnCardRel, [
        "QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config",
        "qs\\.services", "qs\\.modules\\.settings", "qs\\.modules\\.settings\\.editors"
    ]);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /global/i);
    assert.doesNotMatch(src, /\bcfg\./, "VPN card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "VPN card is global-only");

    const enabledRow = rowBlock(src, "utilities.vpn.enabled");
    findComponentBlock(enabledRow, "M3Switch", /checked:\s*Config\.utilities\.vpn\.enabled\b/, "VPN enable switch");
    assert.match(enabledRow, /onToggled:\s*checked\s*=>\s*Config\.utilities\.vpn\.enabled\s*=\s*checked/);

    const providerRow = rowBlock(src, "utilities.vpn.selectedProvider");
    const dropdown = findComponentBlock(
        providerRow,
        "SettingDropdown",
        /current:\s*Config\.utilities\.vpn\.selectedProvider\b/,
        "selected provider dropdown"
    );
    assert.match(dropdown, /options:\s*root\.providerOptions\b/);
    assert.match(dropdown, /onSelected:\s*\w+\s*=>\s*Config\.utilities\.vpn\.selectedProvider\s*=\s*\w+/);

    const optionsBody = functionBody(src, "readonly property var providerOptions:");
    assert.match(optionsBody, /value:\s*""/);
    assert.match(optionsBody, /label:\s*"None"/);
    assert.match(optionsBody, /Config\.utilities\.vpn\.providers/);
    assert.match(optionsBody, /displayName/);
    assert.match(optionsBody, /\.name\b/);
    assert.match(optionsBody, /\.id\b/);

    const providersRow = rowBlock(src, "utilities.vpn.providers");
    assert.match(providersRow, /id:\s*providersRow\b/);
    const editor = findComponentBlock(
        src,
        "VpnProvidersEditor",
        /value:\s*Config\.utilities\.vpn\.providers\b/,
        "VPN providers editor"
    );
    assert.match(editor, /interactive:\s*!\s*providersRow\.scopeBlocked\b/);
    assert.match(editor, /onEdited:\s*list\s*=>\s*Config\.utilities\.vpn\.providers\s*=\s*list/);
});

test("UtilitiesGameModeCard is global-only and binds the game mode options map directly on Config", () => {
    assert.ok(fs.existsSync(path.join(root, gameCardRel)), `${gameCardRel} should exist`);
    const src = read(gameCardRel);
    assert.ok(lineCount(src) <= 300, `${gameCardRel}: ${lineCount(src)} lines`);

    assertImports(src, gameCardRel, [
        "QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config",
        "qs\\.services", "qs\\.modules\\.settings", "qs\\.modules\\.settings\\.editors"
    ]);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /Hyprland/);
    assert.match(src, /GameMode|game mode/);
    assert.match(src, /override/i);
    assert.doesNotMatch(src, /\bcfg\./, "Game mode card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "Game mode card is global-only");

    const optionsRow = rowBlock(src, "utilities.gameMode.options");
    assert.match(optionsRow, /id:\s*optionsRow\b/);
    const editor = findComponentBlock(
        src,
        "GameModeOptionsEditor",
        /value:\s*Config\.utilities\.gameMode\.options\b/,
        "game mode options editor"
    );
    assert.match(editor, /interactive:\s*!\s*optionsRow\.scopeBlocked\b/);
    assert.match(editor, /onEdited:\s*map\s*=>\s*Config\.utilities\.gameMode\.options\s*=\s*map/);
});

test("VpnProvidersEditor exposes value/edited, edits all provider fields and adds/removes fresh rows", () => {
    assert.ok(fs.existsSync(path.join(root, vpnEditorRel)), `${vpnEditorRel} should exist`);
    const src = read(vpnEditorRel);
    assert.ok(lineCount(src) <= 300, `${vpnEditorRel}: ${lineCount(src)} lines`);

    assertImports(src, vpnEditorRel, [
        "QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components",
        "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"
    ]);
    assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);
    assert.match(src, /Editors\.asArray\(/);
    assert.match(src, /Editors\.formatCommandTokens\(/);
    assert.match(src, /Editors\.parseCommandTokens\(/);

    assert.match(src, /property\s+var\s+value\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+var\s+rows\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+bool\s+interactive\s*:\s*true/);
    assert.match(src, /signal\s+edited\s*\(\s*var\s+list\s*\)/);

    assert.match(src, /Vpn\.generateId\(/);
    assert.match(src, /"vpn-" \+ Date\.now\(\)\.toString\(36\)/);
    assert.match(functionBody(src, "function syncFromValue("), /Editors\.asArray\(root\.value\)/);
    assert.match(src, /onValueChanged\s*:[\s\S]{0,140}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
    assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,120}syncFromValue/);

    for (const field of ["name", "displayName", "interface", "connectCmd", "disconnectCmd"])
        assert.match(src, new RegExp(`"${field}"`), `missing provider field ${field}`);
    assert.match(src, /modelData\.id\b/);
    assert.match(src, /modelData\.displayName\b/);
    assert.match(src, /modelData\.name\b/);
    assert.match(src, /modelData\.interface\b/);

    const normalizeBody = functionBody(src, "function normalizeProvider(");
    assert.match(normalizeBody, /Object\.keys\(source\)/);
    assert.match(normalizeBody, /!(?:\(key in copy\)|key in copy)|key in copy/);
    assert.match(normalizeBody, /copyValue\(/, "unknown provider fields must be preserved");

    const syncBody = functionBody(src, "function syncFromValue(");
    assert.match(syncBody, /generateId\(/, "empty or duplicate provider ids must fall back to a generated id");

    const cloneBody = functionBody(src, "function cloneRows(");
    assert.match(cloneBody, /Editors\.asArray\(root\.rows\)/);
    assert.match(cloneBody, /copyValue\(/);
    const commitBody = functionBody(src, "function commit(");
    assert.match(commitBody, /edited\(/);
    assert.match(commitBody, /cloneRows\(/);

    const addBody = functionBody(src, "function addRow(");
    assert.match(addBody, /generateId\(/);
    assert.match(addBody, /name:\s*"custom"/);
    assert.match(addBody, /displayName:\s*""/);
    assert.match(addBody, /interface:\s*""/);
    assert.match(addBody, /connectCmd:\s*\[\s*\]/);
    assert.match(addBody, /disconnectCmd:\s*\[\s*\]/);
    assert.match(addBody, /push\(/);
    assert.match(addBody, /commit\(/);

    const removeBody = functionBody(src, "function removeRow(");
    assert.match(removeBody, /splice\(/);
    assert.match(removeBody, /commit\(/);

    for (const fn of ["setField", "setCommand"]) {
        const body = functionBody(src, `function ${fn}(`);
        assert.match(body, /edited\(|commit\(/, `${fn} must commit edits`);
    }
    assert.match(functionBody(src, "function setCommand("), /Editors\.parseCommandTokens\(/);

    assert.match(src, /Repeater\s*\{[\s\S]{0,120}model:\s*root\.rows\b/);
    assert.match(src, /Repeater[\s\S]*?SettingTextField\s*\{/);
    for (const draft of ["nameDraft", "displayNameDraft", "interfaceDraft", "connectDraft", "disconnectDraft"]) {
        assert.match(src, new RegExp(`property\\s+string\\s+${draft}:`), `missing ${draft}`);
        assert.match(src, new RegExp(`text:\\s*providerCard\\.${draft}\\b`), `missing field using ${draft}`);
    }
    assert.match(src, /Editors\.formatCommandTokens\(modelData\.connectCmd\)/);
    assert.match(src, /Editors\.formatCommandTokens\(modelData\.disconnectCmd\)/);
    assert.match(src, /IconButton\s*\{[\s\S]{0,200}icon:\s*"(?:delete|close)"/);
    assert.match(src, /onClicked:\s*[\s\S]{0,80}removeRow\(/);
    assert.match(src, /PillButton\s*\{[\s\S]{0,200}onClicked:\s*[\s\S]{0,80}addRow\(/);
    assert.match(src, /text:\s*"ID: "\s*\+/);

    assert.doesNotMatch(src, /\broot\.value\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
    assert.doesNotMatch(src, /\broot\.value\s*\[[^\]]+\]\s*=/);
    assert.doesNotMatch(src, /\bvalue\.push\s*\(/);
});

test("GameModeOptionsEditor edits key/value rows, skips empty keys, ignores duplicate renames and emits fresh maps", () => {
    assert.ok(fs.existsSync(path.join(root, gameEditorRel)), `${gameEditorRel} should exist`);
    const src = read(gameEditorRel);
    assert.ok(lineCount(src) <= 300, `${gameEditorRel}: ${lineCount(src)} lines`);

    assertImports(src, gameEditorRel, [
        "QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components",
        "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"
    ]);
    assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);
    assert.match(src, /Editors\.parseOptionValue\(/);

    assert.match(src, /property\s+var\s+value\s*:\s*\(\s*\{\s*\}\s*\)/);
    assert.match(src, /property\s+var\s+rows\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+bool\s+interactive\s*:\s*true/);
    assert.match(src, /signal\s+edited\s*\(\s*var\s+map\s*\)/);

    assert.match(src, /onValueChanged\s*:[\s\S]{0,140}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
    assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,120}syncFromValue/);

    const addDefaults = blockAfter(src, src.indexOf("addDefaults") + "addDefaults".length);
    assert.match(addDefaults, /key:\s*""/);
    assert.match(addDefaults, /value:\s*"0"/);

    const syncBody = functionBody(src, "function syncFromValue(");
    assert.match(syncBody, /rowsFromValue\(/);
    assert.match(syncBody, /Object\.keys\(/);

    const buildBody = functionBody(src, "function buildMap(");
    assert.match(buildBody, /key\s*=\s*String\(/);
    assert.match(buildBody, /trim\(\)/);
    assert.match(buildBody, /if\s*\(\s*key\.length\s*===\s*0\s*\)\s*continue/);
    assert.match(buildBody, /Editors\.parseOptionValue\(/);

    const duplicateBody = functionBody(src, "function isDuplicateKey(");
    assert.match(duplicateBody, /i\s*===\s*index/);
    assert.match(src, /function\s+setKey\(/);
    const setKeyBody = functionBody(src, "function setKey(");
    assert.match(setKeyBody, /isDuplicateKey\(/);
    assert.match(setKeyBody, /return false/);

    const commitBody = functionBody(src, "function commit(");
    assert.match(commitBody, /edited\(/);
    assert.match(commitBody, /buildMap\(/);

    const addBody = functionBody(src, "function addRow(");
    assert.match(addBody, /cloneRows\(/);
    assert.match(addBody, /push\(/);
    assert.match(addBody, /addDefaults/);

    const removeBody = functionBody(src, "function removeRow(");
    assert.match(removeBody, /splice\(/);
    assert.match(removeBody, /commit\(/);

    const setValueBody = functionBody(src, "function setValue(");
    assert.match(setValueBody, /commit\(/);

    const cloneBody = functionBody(src, "function cloneRows(");
    assert.match(cloneBody, /Editors\.asArray\(root\.rows\)/);

    assert.match(src, /Repeater\s*\{[\s\S]{0,120}model:\s*root\.rows\b/);
    for (const draft of ["keyDraft", "valueDraft"]) {
        assert.match(src, new RegExp(`property\\s+string\\s+${draft}:`), `missing ${draft}`);
        assert.match(src, new RegExp(`text:\\s*optionCard\\.${draft}\\b`), `missing field using ${draft}`);
    }
    assert.match(src, /placeholderText:\s*"option:path"/);
    assert.match(src, /IconButton\s*\{[\s\S]{0,200}icon:\s*"(?:delete|close)"/);
    assert.match(src, /onClicked:\s*[\s\S]{0,80}removeRow\(/);
    assert.match(src, /PillButton\s*\{[\s\S]{0,200}onClicked:\s*[\s\S]{0,80}addRow\(/);

    assert.doesNotMatch(src, /\broot\.value\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
    assert.doesNotMatch(src, /\broot\.value\s*\[[^\]]+\]\s*=/);
    assert.doesNotMatch(src, /\bvalue\.push\s*\(/);
});

test("utilities search index covers VPN providers and game mode option overrides", () => {
    const search = loadLibrary(searchRel);
    const vpnEntry = search.entries.find(entry => entry.page === "utilities" && /\bvpn\b/i.test(entry.title));
    assert.ok(vpnEntry, "missing dedicated VPN search entry");
    assert.match(vpnEntry.description + " " + vpnEntry.keywords, /provider/i);
    assert.match(vpnEntry.keywords, /wireguard/);
    assert.match(vpnEntry.keywords, /connect/i);

    const gameEntry = search.entries.find(entry => entry.page === "utilities" && /game mode/i.test(entry.title));
    assert.ok(gameEntry, "missing dedicated game mode search entry");
    assert.match(gameEntry.description + " " + gameEntry.keywords, /hyprland/i);
    assert.match(gameEntry.description + " " + gameEntry.keywords, /override/i);

    for (const query of ["vpn provider", "wireguard", "game mode options", "hyprland", "overrides"]) {
        assert.ok(
            search.find(query).some(entry => entry.page === "utilities"),
            `search '${query}' has no utilities result`
        );
    }
});

test("defaults carry VPN and game mode shapes and all task files stay within 300 lines", () => {
    const defaults = loadLibrary(defaultsRel).utilities;
    assert.equal(typeof defaults.vpn.enabled, "boolean");
    assert.equal(typeof defaults.vpn.selectedProvider, "string");
    assert.ok(Array.isArray(defaults.vpn.providers));
    assert.equal(typeof defaults.gameMode.options, "object");
    assert.ok(Object.keys(defaults.gameMode.options).length > 0);

    for (const rel of [pageRel, vpnCardRel, gameCardRel, vpnEditorRel, gameEditorRel, searchRel, editorsRel]) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const lines = lineCount(read(rel));
        assert.ok(lines <= 300, `${rel}: ${lines} lines`);
    }
});
