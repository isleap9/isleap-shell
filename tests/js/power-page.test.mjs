import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";
const configRel = "quickshell/config/Config.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const powerRel = "quickshell/modules/settings/pages/PowerPage.qml";
const idleRel = "quickshell/modules/settings/editors/IdleTimeoutsEditor.qml";
const batteryRel = "quickshell/modules/settings/editors/BatteryWarnLevelsEditor.qml";

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function lineCount(src) {
    return src.endsWith("\n") ? src.slice(0, -1).split("\n").length : src.split("\n").length;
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

function componentBlocks(src, type) {
    const blocks = [];
    const finder = new RegExp(`\\b${type}\\s*\\{`, "g");
    let match;
    while ((match = finder.exec(src))) {
        blocks.push(blockAfter(src, match.index + match[0].length - 1));
    }
    return blocks;
}

function findComponentBlock(src, type, pattern, label) {
    const found = componentBlocks(src, type).find(block => pattern.test(block));
    assert.ok(found, `missing ${type} block for ${label}`);
    return found;
}

function addDefaultsBlock(src) {
    const marker = "addDefaults";
    const start = src.indexOf(marker);
    assert.ok(start >= 0, "missing addDefaults");
    return blockAfter(src, start + marker.length);
}

test("catalog registers power page in System before language and services", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);

    const power = catalog.find(page => page.id === "power");
    assert.ok(power, "catalog missing power page");
    assert.equal(power.perScreen, false);
    assert.equal(power.section, "System");
    assert.equal(power.implemented, true);
    assert.notEqual(power.resettable, false);
    assert.ok(ids.indexOf("power") < ids.indexOf("language"), "power must come before language");
    assert.ok(ids.indexOf("power") < ids.indexOf("services"), "power must come before services");

    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof power[field] === "string" && power[field].length > 0, `power: ${field} must not be empty`);
    assert.match(power.keywords, /idle/i);
    assert.match(power.keywords, /battery/i);
});

test("loader maps power and search indexes idle and battery controls", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);
    const loader = read(loaderRel);

    const match = /case\s+"power":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing power case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*PowerPage\\s*\\{\\s*\\}`),
        "power loader case must map to PowerPage"
    );

    assert.ok(search.entries.some(entry => entry.page === "power"), "no search entries for power");
    for (const query of [
        "power", "idle", "timeout", "action", "return", "inhibit", "audio", "charging",
        "lock", "sleep", "battery", "critical", "warn", "level", "message", "icon"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "power"), `search '${query}' has no power result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("defaults carry the complete idle and battery shapes", () => {
    const defaults = loadLibrary(defaultsRel);
    const idle = defaults.general.idle;
    const battery = defaults.general.battery;

    for (const key of ["lockBeforeSleep", "inhibitWhenAudio", "inhibitWhenCharging"])
        assert.equal(typeof idle[key], "boolean", `general.idle.${key} must be boolean`);
    assert.ok(Array.isArray(idle.timeouts), "general.idle.timeouts must be an array");
    assert.ok(idle.timeouts.length > 0, "general.idle.timeouts defaults must not be empty");
    for (const timeout of idle.timeouts) {
        for (const field of ["enabled", "timeout", "idleAction", "returnAction", "inhibitWhenAudio", "inhibitWhenCharging", "respectInhibitors"])
            assert.ok(field in timeout, `timeout default missing ${field}`);
    }

    assert.equal(typeof battery.criticalLevel, "number");
    assert.ok(Array.isArray(battery.warnLevels), "general.battery.warnLevels must be an array");
    assert.ok(battery.warnLevels.length > 0, "general.battery.warnLevels defaults must not be empty");
    for (const warn of battery.warnLevels)
        for (const field of ["level", "title", "message", "icon", "critical"])
            assert.ok(field in warn, `warn level default missing ${field}`);
});

test("PowerPage stays within 300 lines and edits global idle and battery keys directly", () => {
    assert.ok(fs.existsSync(path.join(root, powerRel)), `${powerRel} should exist`);
    const src = read(powerRel);

    assert.ok(lineCount(src) <= 300, `${powerRel}: ${lineCount(src)} lines`);
    for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings", "qs\\.modules\\.settings\\.editors"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${powerRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);

    assert.doesNotMatch(src, /\bcfg\./, "global-only PowerPage must use Config directly");
    assert.doesNotMatch(src, /SettingsScope\.config\b/, "global-only PowerPage must not bind SettingsScope.config");

    for (const name of ["inhibitWhenAudio", "inhibitWhenCharging", "lockBeforeSleep"]) {
        findComponentBlock(
            src,
            "M3Switch",
            new RegExp(`checked:\\s*Config\\.general\\.idle\\.${name}\\b`),
            `general.idle.${name} switch`
        );
        assert.match(
            src,
            new RegExp(`onToggled:\\s*checked\\s*=>\\s*Config\\.general\\.idle\\.${name}\\s*=\\s*checked`),
            `PowerPage missing onToggled for general.idle.${name}`
        );
    }

    const idleEditor = findComponentBlock(src, "IdleTimeoutsEditor", /value:\s*Config\.general\.idle\.timeouts\b/, "idle timeouts editor");
    assert.match(idleEditor, /onEdited:\s*list\s*=>\s*Config\.general\.idle\.timeouts\s*=\s*list/);

    const batteryStepper = findComponentBlock(
        src,
        "SettingStepper",
        /value:\s*Config\.general\.battery\.criticalLevel\b/,
        "battery critical level stepper"
    );
    assert.match(batteryStepper, /from:\s*0\b/);
    assert.match(batteryStepper, /to:\s*100\b/);
    assert.match(src, /onChanged:\s*value\s*=>\s*Config\.general\.battery\.criticalLevel\s*=\s*(?:Math\.round\()?value\)?\s*(?:;)?/);

    const batteryEditor = findComponentBlock(
        src,
        "BatteryWarnLevelsEditor",
        /value:\s*Config\.general\.battery\.warnLevels\b/,
        "battery warn levels editor"
    );
    assert.match(batteryEditor, /onEdited:\s*list\s*=>\s*Config\.general\.battery\.warnLevels\s*=\s*list/);
});

test("PowerPage resetPage guards monitor scope and restores deep-cloned idle/battery defaults", () => {
    const src = read(powerRel);
    const resetBody = functionBody(src, "function resetPage(): void");

    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.doesNotMatch(resetBody, /Config\.general\.idle\s*=/);
    assert.doesNotMatch(resetBody, /Config\.general\.battery\s*=/);
    assert.match(resetBody, /JSON\.parse\(JSON\.stringify\(Defaults\.general\.idle\)\)/);
    assert.match(resetBody, /JSON\.parse\(JSON\.stringify\(Defaults\.general\.battery\)\)/);
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/, "resetPage must complete synchronously without a page-local timer");
    assert.doesNotMatch(src, /\bTimer\s*\{/, "PowerPage must not own a reset Timer");

    for (const key of ["lockBeforeSleep", "inhibitWhenAudio", "inhibitWhenCharging", "timeouts"]) {
        assert.match(
            resetBody,
            new RegExp(`Config\\.general\\.idle\\.${key}\\s*=\\s*idle\\.${key}\\s*;`),
            `resetPage missing general.idle.${key}`
        );
    }
    for (const key of ["criticalLevel", "warnLevels"]) {
        assert.match(
            resetBody,
            new RegExp(`Config\\.general\\.battery\\.${key}\\s*=\\s*battery\\.${key}\\s*;`),
            `resetPage missing general.battery.${key}`
        );
    }
});

test("Config.qml supports a guarded synchronous batch update with a single adapter write", () => {
    const config = read(configRel);
    const batchBody = functionBody(config, "function batchUpdate(");

    assert.match(config, /property\s+bool\s+_adapterWritesSuspended\s*:\s*false/);
    assert.match(batchBody, /typeof update !== "function"/);
    assert.match(batchBody, /root\._adapterWritesSuspended\s*=\s*true\s*;/);
    assert.match(batchBody, /try\s*\{[\s\S]{0,40}update\(\)\s*;/);
    assert.match(batchBody, /finally\s*\{[\s\S]{0,120}root\._adapterWritesSuspended\s*=\s*wasSuspended\s*;/);
    assert.match(batchBody, /if\s*\(!wasSuspended\)\s*configFile\.writeAdapter\(\)\s*;/);
    assert.match(
        config,
        /onFileChanged:\s*reload\(\)\s*\n\s*onAdapterUpdated:\s*\{[\s\S]{0,140}if\s*\(!root\._adapterWritesSuspended\)\s*writeAdapter\(\)\s*;[\s\S]{0,40}\}/,
        "per-property adapter writes must be skipped while a batch is active"
    );
});

for (const [rel, label] of [
    [idleRel, "IdleTimeoutsEditor"],
    [batteryRel, "BatteryWarnLevelsEditor"]
]) {
    test(`${label} exposes value/edited, uses shared helpers and never mutates value`, () => {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);

        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
        for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
            assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);
        assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);
        assert.match(src, /Editors\.asArray\(/);
        assert.match(src, /Editors\.clampNumber\(/);

        assert.match(src, /property\s+var\s+value\s*:\s*\[\s*\]/);
        assert.match(src, /property\s+var\s+rows\s*:\s*\[\s*\]/);
        assert.match(src, /signal\s+edited\s*\(\s*var\s+list\s*\)/);

        assert.match(functionBody(src, "function syncFromValue("), /Editors\.asArray\(root\.value\)/);
        assert.match(src, /onValueChanged\s*:[\s\S]{0,140}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
        assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,140}syncFromValue/);

        const cloneBody = functionBody(src, "function cloneRows(");
        assert.match(cloneBody, /Editors\.asArray\(root\.rows\)/);
        assert.match(cloneBody, /copyValue\(/, "cloneRows must deep-copy rows");

        const commitBody = functionBody(src, "function commit(");
        assert.match(commitBody, /edited\(/, "commit must emit edited");
        assert.match(commitBody, /cloneRows\(/, "commit must emit fresh row copies");

        const addBody = functionBody(src, "function addRow(");
        assert.match(addBody, /addDefaults/);
        assert.match(addBody, /push\(/);
        assert.match(addBody, /commit\(/);

        const removeBody = functionBody(src, "function removeRow(");
        assert.match(removeBody, /splice\(/);
        assert.match(removeBody, /commit\(/);

        assert.doesNotMatch(src, /\broot\.value\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
        assert.doesNotMatch(src, /\broot\.value\s*\[[^\]]+\]\s*=/);
        assert.doesNotMatch(src, /\bvalue\.push\s*\(/);
    });
}

test("IdleTimeoutsEditor covers all timeout fields, add defaults, action parsing and clamping", () => {
    const src = read(idleRel);

    for (const field of ["enabled", "timeout", "idleAction", "returnAction", "inhibitWhenAudio", "inhibitWhenCharging", "respectInhibitors"])
        assert.match(src, new RegExp(`modelData\\.${field}\\b`), `IdleTimeoutsEditor missing modelData.${field}`);

    const defaults = addDefaultsBlock(src);
    assert.match(defaults, /\benabled:\s*true\b/);
    assert.match(defaults, /\btimeout:\s*300\b/);
    assert.match(defaults, /idleAction:\s*"dpms off"/);
    assert.match(defaults, /returnAction:\s*null\b/);
    assert.match(defaults, /inhibitWhenAudio:\s*false\b/);
    assert.match(defaults, /inhibitWhenCharging:\s*false\b/);
    assert.match(defaults, /respectInhibitors:\s*true\b/);

    const stepper = findComponentBlock(src, "SettingStepper", /modelData\.timeout\b/, "idle timeout stepper");
    assert.match(stepper, /from:\s*0\b/);
    assert.match(stepper, /step:\s*\d+/);
    assert.match(stepper, /onChanged:/);

    for (const field of ["idleAction", "returnAction"]) {
        findComponentBlock(
            src,
            "SettingTextField",
            new RegExp(`text:\\s*timeoutCard\\.${field}Draft\\b`),
            `idle ${field} field`
        );
        assert.match(
            src,
            new RegExp(`property\\s+string\\s+${field}Draft:\\s*root\\.actionText\\(modelData\\.${field}\\b`),
            `missing ${field} draft from actionText`
        );
        assert.match(src, new RegExp(`onEdited:[^\\n]*timeoutCard\\.${field}Draft\\s*=\\s*value`), `${field} must update its draft`);
        assert.match(src, new RegExp(`setAction\\([^)]*"${field}"`), `missing ${field} edit handler`);
    }

    for (const field of ["enabled", "inhibitWhenAudio", "inhibitWhenCharging", "respectInhibitors"]) {
        findComponentBlock(
            src,
            "M3Switch",
            new RegExp(`checked:\\s*[^\\n]*modelData\\.${field}\\b`),
            `idle ${field} switch`
        );
        assert.match(src, new RegExp(`setBoolean\\([^)]*"${field}"`), `missing ${field} toggle handler`);
    }

    assert.match(src, /IconButton\s*\{[\s\S]{0,200}icon:\s*"(?:delete|close)"/);
    assert.match(src, /onClicked:\s*[\s\S]{0,120}removeRow\(/);
    assert.match(src, /PillButton\s*\{[\s\S]{0,200}onClicked:\s*[\s\S]{0,80}addRow\(/);

    const actionTextBody = functionBody(src, "function actionText(");
    assert.match(actionTextBody, /Array\.isArray\(value\)/);
    assert.match(actionTextBody, /join\(\s*", "\s*\)/);
    assert.match(actionTextBody, /String\(value\)/);

    const toArrayBody = functionBody(src, "function toArray(");
    assert.match(toArrayBody, /String\(/);
    assert.match(toArrayBody, /split\(/);
    assert.match(toArrayBody, /trim\(\)/);
    assert.match(toArrayBody, /filter\(/);

    const actionFieldBody = functionBody(src, "function actionField(");
    assert.match(actionFieldBody, /Array\.isArray\(previous\)/);
    assert.match(actionFieldBody, /toArray\(text\)/);
    assert.match(actionFieldBody, /previous === null/);
    assert.match(src, /ActionField/, "document the ActionField helper contract");

    const timeoutSetter = functionBody(src, "function setTimeoutValue(");
    assert.match(timeoutSetter, /Editors\.clampNumber\([^)]*0\s*,\s*86400\s*,\s*300\s*\)/);
    assert.match(timeoutSetter, /isNaN\(/);

    const normalizeBody = functionBody(src, "function normalizeTimeout(");
    assert.match(normalizeBody, /Editors\.clampNumber\([^)]*0\s*,\s*86400\s*,\s*300\s*\)/);
    assert.match(normalizeBody, /Object\.keys\(source\)/);
    assert.match(normalizeBody, /copyValue\(/);
});

test("BatteryWarnLevelsEditor covers all warn fields, add defaults, text fields and clamping", () => {
    const src = read(batteryRel);

    for (const field of ["level", "title", "message", "icon", "critical"])
        assert.match(src, new RegExp(`modelData\\.${field}\\b`), `BatteryWarnLevelsEditor missing modelData.${field}`);

    const defaults = addDefaultsBlock(src);
    assert.match(defaults, /\blevel:\s*15\b/);
    assert.match(defaults, /title:\s*"Low battery"/);
    assert.match(defaults, /message:\s*""/);
    assert.match(defaults, /icon:\s*"battery_android_frame_2"/);
    assert.match(defaults, /critical:\s*false\b/);

    const stepper = findComponentBlock(src, "SettingStepper", /modelData\.level\b/, "battery warning level stepper");
    assert.match(stepper, /from:\s*1\b/);
    assert.match(stepper, /to:\s*100\b/);
    assert.match(stepper, /step:\s*1\b/);
    assert.match(stepper, /onChanged:/);

    for (const field of ["title", "message", "icon"]) {
        findComponentBlock(
            src,
            "SettingTextField",
            new RegExp(`text:\\s*warnCard\\.${field}Draft\\b`),
            `battery ${field} field`
        );
        assert.match(
            src,
            new RegExp(`property\\s+string\\s+${field}Draft:[^\\n]*modelData\\.${field}\\b`),
            `missing ${field} draft from modelData`
        );
        assert.match(src, new RegExp(`onEdited:[^\\n]*warnCard\\.${field}Draft\\s*=\\s*value`), `${field} must update its draft`);
        assert.match(src, new RegExp(`setField\\([^)]*"${field}"`), `missing ${field} edit handler`);
    }

    findComponentBlock(src, "M3Switch", /checked:\s*[^\n]*modelData\.critical\b/, "battery critical switch");
    assert.match(src, /setBoolean\([^)]*"critical"/);

    assert.match(src, /IconButton\s*\{[\s\S]{0,200}icon:\s*"(?:delete|close)"/);
    assert.match(src, /onClicked:\s*[\s\S]{0,120}removeRow\(/);
    assert.match(src, /PillButton\s*\{[\s\S]{0,200}onClicked:\s*[\s\S]{0,80}addRow\(/);

    const levelSetter = functionBody(src, "function setLevel(");
    assert.match(levelSetter, /Editors\.clampNumber\([^)]*1\s*,\s*100\s*,\s*15\s*\)/);
    assert.match(levelSetter, /isNaN\(/);

    const normalizeBody = functionBody(src, "function normalizeWarn(");
    assert.match(normalizeBody, /Editors\.clampNumber\([^)]*1\s*,\s*100\s*,\s*15\s*\)/);
    assert.match(normalizeBody, /Object\.keys\(source\)/);
    assert.match(normalizeBody, /copyValue\(/);
});
