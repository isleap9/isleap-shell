import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const editorRel = "quickshell/modules/settings/editors/LauncherActionsEditor.qml";
const cardRel = "quickshell/modules/settings/pages/launcher/LauncherActionsCard.qml";
const pageRel = "quickshell/modules/settings/pages/LauncherPage.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const editorsRel = "quickshell/modules/settings/SettingsEditors.js";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const editorsPath = path.join(root, editorsRel);

const cardImports = [
    "QtQuick",
    "QtQuick\\.Layouts",
    "qs\\.components",
    "qs\\.config",
    "qs\\.services",
    "qs\\.modules\\.settings",
    "qs\\.modules\\.settings\\.editors"
];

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

function loadEditors() {
    return loadQmlLibrary(editorsPath, [
        "normalizeLauncherActions",
        "launcherModeFromCommand",
        "launcherCommandWithMode"
    ]);
}

function rowBlock(src, scopePath) {
    const finder = /SettingRow\s*\{/g;
    let match;
    while ((match = finder.exec(src))) {
        const body = blockAfter(src, match.index);
        if (new RegExp(`scopePath:\\s*"${scopePath.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}"`).test(body))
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

test("normalizeLauncherActions emits fresh normalized copies preserving unknown keys and dropping legacy fields", () => {
    const normalize = loadEditors().normalizeLauncherActions;
    const input = [{
        name: "Foo",
        icon: "bolt",
        description: "Run a command",
        command: ["echo", "a b"],
        enabled: false,
        dangerous: true,
        autocomplete: "calc",
        setMode: "dark",
        extra: { nested: [1, { x: 2 }] }
    }];

    const out = normalize(input);
    assert.deepEqual(out, [{
        name: "Foo",
        icon: "bolt",
        description: "Run a command",
        command: ["echo", "a b"],
        enabled: false,
        dangerous: true,
        extra: { nested: [1, { x: 2 }] }
    }]);
    assert.deepEqual(Object.keys(out[0]), [
        "name", "icon", "description", "command", "enabled", "dangerous", "extra"
    ]);
    assert.equal("autocomplete" in out[0], false, "legacy autocomplete field must not be stored");
    assert.equal("setMode" in out[0], false, "legacy setMode field must not be stored");
    assert.notStrictEqual(out, input);
    assert.notStrictEqual(out[0], input[0]);
    assert.notStrictEqual(out[0].command, input[0].command);
    assert.notStrictEqual(out[0].extra, input[0].extra);
    assert.notStrictEqual(out[0].extra.nested, input[0].extra.nested);

    out[0].name = "Changed";
    out[0].command.push("mutated");
    out[0].extra.nested.push("mutated");
    assert.equal(input[0].name, "Foo");
    assert.deepEqual(input[0].command, ["echo", "a b"]);
    assert.deepEqual(input[0].extra.nested, [1, { x: 2 }]);

    const again = normalize(input);
    assert.deepEqual(again[0], {
        name: "Foo",
        icon: "bolt",
        description: "Run a command",
        command: ["echo", "a b"],
        enabled: false,
        dangerous: true,
        extra: { nested: [1, { x: 2 }] }
    });
    assert.notStrictEqual(again, out);
    assert.notStrictEqual(again[0], out[0]);
});

test("normalizeLauncherActions drops autocomplete and setMode fields for every value", () => {
    const normalize = loadEditors().normalizeLauncherActions;

    for (const mode of ["calc", "scheme", "variant", "wallpaper", "light", "dark", "", "bogus", 1, null, undefined]) {
        const row = normalize([{ autocomplete: mode, setMode: mode, extra: "kept" }])[0];
        assert.equal("autocomplete" in row, false, `autocomplete ${JSON.stringify(mode)} must be dropped`);
        assert.equal("setMode" in row, false, `setMode ${JSON.stringify(mode)} must be dropped`);
        assert.equal(row.extra, "kept");
    }
});

test("launcher mode helpers derive dropdown values and map selections to command tokens", () => {
    const { launcherModeFromCommand, launcherCommandWithMode } = loadEditors();

    assert.equal(launcherModeFromCommand(["autocomplete", "calc"], "autocomplete"), "calc");
    for (const mode of ["calc", "scheme", "variant", "wallpaper"])
        assert.equal(launcherModeFromCommand(["autocomplete", mode], "autocomplete"), mode);
    for (const mode of ["light", "dark"])
        assert.equal(launcherModeFromCommand(["setMode", mode], "setMode"), mode);
    assert.equal(launcherModeFromCommand([], "autocomplete"), "");
    assert.equal(launcherModeFromCommand(["autocomplete"], "autocomplete"), "");
    assert.equal(launcherModeFromCommand(["autocomplete", "bogus"], "autocomplete"), "");
    assert.equal(launcherModeFromCommand(["setMode", "purple"], "setMode"), "");
    assert.equal(launcherModeFromCommand(["echo", "calc"], "autocomplete"), "");
    assert.equal(launcherModeFromCommand(["autocomplete", "calc"], "setMode"), "");
    assert.equal(launcherModeFromCommand("echo hi", "autocomplete"), "");

    const current = ["autocomplete", "calc"];
    const next = launcherCommandWithMode(current, "autocomplete", "wallpaper");
    assert.deepEqual(next, ["autocomplete", "wallpaper"]);
    assert.deepEqual(current, ["autocomplete", "calc"], "input command tokens must not be mutated");
    assert.deepEqual(launcherCommandWithMode(["echo", "hi"], "setMode", "dark"), ["setMode", "dark"]);
    assert.deepEqual(launcherCommandWithMode(["echo", "hi"], "autocomplete", "calc"), ["autocomplete", "calc"]);

    assert.deepEqual(launcherCommandWithMode(["autocomplete", "calc"], "autocomplete", ""), []);
    assert.deepEqual(launcherCommandWithMode(["setMode", "light"], "setMode", ""), []);
    assert.deepEqual(launcherCommandWithMode(["echo", "hi"], "autocomplete", ""), ["echo", "hi"]);
    assert.deepEqual(launcherCommandWithMode(["autocomplete", "bogus"], "autocomplete", ""), ["autocomplete", "bogus"]);
    assert.deepEqual(launcherCommandWithMode(["setMode", "dark"], "autocomplete", ""), ["setMode", "dark"]);
    assert.deepEqual(launcherCommandWithMode(["echo", "hi"], "autocomplete", "bogus"), ["echo", "hi"]);
});

test("normalizeLauncherActions applies defaults and command coercion and accepts list models", () => {
    const normalize = loadEditors().normalizeLauncherActions;

    assert.deepEqual(normalize([null, undefined, "not-an-object"]), [
        { name: "", icon: "", description: "", command: [], enabled: true, dangerous: false },
        { name: "", icon: "", description: "", command: [], enabled: true, dangerous: false },
        { name: "", icon: "", description: "", command: [], enabled: true, dangerous: false }
    ]);

    const coerced = normalize([
        { command: "echo hi", enabled: undefined },
        { command: null, enabled: 0, dangerous: 1 },
        { command: { values: ["a", "b", 3] }, name: 7, icon: null, description: 9 }
    ]);
    assert.deepEqual(coerced[0], {
        name: "", icon: "", description: "", command: ["echo hi"], enabled: true, dangerous: false
    });
    assert.deepEqual(coerced[1], {
        name: "", icon: "", description: "", command: [], enabled: true, dangerous: true
    });
    assert.deepEqual(coerced[2], {
        name: "7", icon: "", description: "9", command: ["a", "b", "3"], enabled: true, dangerous: false
    });

    const emptyInput = [];
    const emptyOut = normalize(emptyInput);
    assert.deepEqual(emptyOut, []);
    assert.notStrictEqual(emptyOut, emptyInput);
    assert.deepEqual(normalize(null), []);
    assert.deepEqual(normalize(undefined), []);
    assert.deepEqual(normalize({}), []);
    const listModel = normalize({ values: [{ name: "From model", command: ["true"] }] });
    assert.deepEqual(listModel, [{
        name: "From model", icon: "", description: "", command: ["true"], enabled: true, dangerous: false
    }]);
});

test("LauncherActionsEditor exposes value/edited, options and command parse/format wiring", () => {
    assert.ok(fs.existsSync(path.join(root, editorRel)), `${editorRel} should exist`);
    const src = read(editorRel);
    assert.ok(lineCount(src) <= 300, `${editorRel}: ${lineCount(src)} lines`);

    for (const imp of [
        "QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components",
        "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"
    ])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${editorRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);

    assert.match(src, /property\s+var\s+value\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+var\s+rows\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+bool\s+interactive\s*:\s*true/);
    assert.match(src, /signal\s+edited\s*\(\s*var\s+list\s*\)/);

    assert.match(src, /Editors\.normalizeLauncherActions\(/);
    assert.match(src, /Editors\.asArray\(/);
    assert.match(src, /Editors\.parseCommandTokens\(/);
    assert.match(src, /Editors\.formatCommandTokens\(/);

    const addDefaultsStart = src.indexOf("addDefaults");
    assert.ok(addDefaultsStart >= 0, "missing addDefaults");
    const addDefaults = blockAfter(src, addDefaultsStart + "addDefaults".length);
    assert.match(addDefaults, /name:\s*"Custom action"/);
    assert.match(addDefaults, /icon:\s*"bolt"/);
    assert.match(addDefaults, /description:\s*""/);
    assert.match(addDefaults, /command:\s*\[\s*\]/);
    assert.match(addDefaults, /enabled:\s*true/);
    assert.match(addDefaults, /dangerous:\s*false/);

    const autocompleteOptions = optionsValues(src, "autocompleteOptions");
    assert.deepEqual(autocompleteOptions.map(option => option.value), ["", "calc", "scheme", "variant", "wallpaper"]);
    for (const option of autocompleteOptions)
        assert.ok(typeof option.label === "string" && option.label.length > 0, "autocomplete option needs a label");

    const setModeOptions = optionsValues(src, "setModeOptions");
    assert.deepEqual(setModeOptions.map(option => option.value), ["", "light", "dark"]);
    for (const option of setModeOptions)
        assert.ok(typeof option.label === "string" && option.label.length > 0, "setMode option needs a label");

    const syncBody = functionBody(src, "function syncFromValue(");
    assert.match(syncBody, /Editors\.asArray\(root\.value\)/);
    assert.match(syncBody, /Editors\.normalizeLauncherActions\(/);
    assert.match(syncBody, /JSON\.stringify\(next\)/);
    assert.match(syncBody, /JSON\.stringify\(root\.rows\)/);
    assert.match(syncBody, /root\.rows\s*=\s*next/);
    assert.match(src, /onValueChanged\s*:[\s\S]{0,140}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
    assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,120}syncFromValue/);

    const cloneBody = functionBody(src, "function cloneRows(");
    assert.match(cloneBody, /Editors\.normalizeLauncherActions\(root\.rows\)/);
    const commitBody = functionBody(src, "function commit(");
    assert.match(commitBody, /edited\(/);
    assert.match(commitBody, /Editors\.normalizeLauncherActions\(root\.rows\)/);

    const setFieldBody = functionBody(src, "function setField(");
    assert.match(setFieldBody, /root\.rows\[index\]\[field\]\s*=/);
    assert.match(setFieldBody, /root\.commit\(\)/);

    const setCommandBody = functionBody(src, "function setCommand(");
    assert.match(setCommandBody, /cloneRows\(\)/);
    assert.match(setCommandBody, /Editors\.parseCommandTokens\(/);
    assert.match(setCommandBody, /copy\[index\]\.command\s*=/);
    assert.match(setCommandBody, /root\.rows\s*=\s*Editors\.normalizeLauncherActions\(copy\)/);
    assert.match(setCommandBody, /root\.commit\(\)/);

    const setCommandTokensBody = functionBody(src, "function setCommandTokens(");
    assert.match(setCommandTokensBody, /cloneRows\(\)/);
    assert.match(setCommandTokensBody, /Editors\.asArray\(tokens\)/);
    assert.match(setCommandTokensBody, /copy\[index\]\.command\s*=/);
    assert.match(setCommandTokensBody, /root\.rows\s*=\s*Editors\.normalizeLauncherActions\(copy\)/);
    assert.match(setCommandTokensBody, /root\.commit\(\)/);

    const setBooleanBody = functionBody(src, "function setBoolean(");
    assert.match(setBooleanBody, /cloneRows\(\)/);
    assert.match(setBooleanBody, /checked\s*===\s*true/);
    assert.match(setBooleanBody, /root\.commit\(\)/);

    assert.doesNotMatch(src, /function\s+setOption\s*\(/, "legacy separate option field writer must be removed");
    assert.doesNotMatch(src, /modelData\.(?:autocomplete|setMode)\b/);

    const addBody = functionBody(src, "function addRow(");
    assert.match(addBody, /cloneRows\(\)/);
    assert.match(addBody, /push\(/);
    assert.match(addBody, /addDefaults/);
    assert.match(addBody, /root\.commit\(\)/);

    const removeBody = functionBody(src, "function removeRow(");
    assert.match(removeBody, /cloneRows\(\)/);
    assert.match(removeBody, /splice\(/);
    assert.match(removeBody, /root\.commit\(\)/);

    assert.doesNotMatch(src, /\broot\.value\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
    assert.doesNotMatch(src, /\broot\.value\s*\[[^\]]+\]\s*=/);
    assert.doesNotMatch(src, /\bvalue\.push\s*\(/);
});

test("LauncherActionsEditor renders all action fields, switches, dropdowns, remove and add controls", () => {
    const src = read(editorRel);
    assert.ok(lineCount(src) <= 300, `${editorRel}: ${lineCount(src)} lines`);

    assert.match(src, /Repeater\s*\{[\s\S]{0,140}model:\s*root\.rows\b/);
    assert.match(src, /required\s+property\s+var\s+modelData/);
    assert.match(src, /required\s+property\s+int\s+index/);

    for (const draft of ["nameDraft", "iconDraft", "descriptionDraft", "commandDraft"]) {
        assert.match(src, new RegExp(`property\\s+string\\s+${draft}:`), `missing ${draft}`);
        assert.match(src, new RegExp(`text:\\s*actionCard\\.${draft}\\b`), `missing field using ${draft}`);
    }
    assert.match(src, /Editors\.formatCommandTokens\(modelData\.command\)/);

    for (const [field, draft] of [
        ["name", "nameDraft"],
        ["icon", "iconDraft"],
        ["description", "descriptionDraft"]
    ]) {
        const block = findComponentBlock(src, "SettingTextField", new RegExp(`text:\\s*actionCard\\.${draft}\\b`), `${field} field`);
        assert.match(
            block,
            new RegExp(`onEdited:[^\\n]*actionCard\\.${draft}\\s*=\\s*value[^\\n]*root\\.setField\\(actionCard\\.index,\\s*"${field}",\\s*value\\)`),
            `${field} field must update its draft and commit the field`
        );
    }

    const commandField = findComponentBlock(
        src,
        "SettingTextField",
        /text:\s*actionCard\.commandDraft\b/,
        "command field"
    );
    assert.match(
        commandField,
        /onEdited:[^\n]*actionCard\.commandDraft\s*=\s*value[^\n]*root\.setCommand\(actionCard\.index,\s*value\)/
    );

    const enabledSwitch = findComponentBlock(
        src,
        "M3Switch",
        /onToggled:[^\n]*setBoolean\(actionCard\.index,\s*"enabled"/,
        "enabled switch"
    );
    assert.match(enabledSwitch, /checked:\s*actionCard\.modelData\.enabled\b/);

    const dangerousSwitch = findComponentBlock(
        src,
        "M3Switch",
        /onToggled:[^\n]*setBoolean\(actionCard\.index,\s*"dangerous"/,
        "dangerous switch"
    );
    assert.match(dangerousSwitch, /checked:\s*actionCard\.modelData\.dangerous\b/);

    const autocompleteDropdown = findComponentBlock(
        src,
        "SettingDropdown",
        /options:\s*root\.autocompleteOptions\b/,
        "autocomplete dropdown"
    );
    assert.match(
        autocompleteDropdown,
        /current:\s*Editors\.launcherModeFromCommand\(\s*actionCard\.modelData\.command,\s*"autocomplete"\s*\)/
    );
    assert.match(
        autocompleteDropdown,
        /Editors\.launcherCommandWithMode\(\s*actionCard\.modelData\.command,\s*"autocomplete",\s*value\s*\)/
    );
    assert.match(autocompleteDropdown, /actionCard\.commandDraft\s*=\s*Editors\.formatCommandTokens\(\s*tokens\s*\)/);
    assert.match(autocompleteDropdown, /root\.setCommandTokens\(\s*actionCard\.index,\s*tokens\s*\)/);

    const setModeDropdown = findComponentBlock(
        src,
        "SettingDropdown",
        /options:\s*root\.setModeOptions\b/,
        "setMode dropdown"
    );
    assert.match(
        setModeDropdown,
        /current:\s*Editors\.launcherModeFromCommand\(\s*actionCard\.modelData\.command,\s*"setMode"\s*\)/
    );
    assert.match(
        setModeDropdown,
        /Editors\.launcherCommandWithMode\(\s*actionCard\.modelData\.command,\s*"setMode",\s*value\s*\)/
    );
    assert.match(setModeDropdown, /actionCard\.commandDraft\s*=\s*Editors\.formatCommandTokens\(\s*tokens\s*\)/);
    assert.match(setModeDropdown, /root\.setCommandTokens\(\s*actionCard\.index,\s*tokens\s*\)/);
    assert.match(src, /command tokens/i, "editor should explain dropdowns write command tokens");

    const removeButton = findComponentBlock(
        src,
        "IconButton",
        /onClicked:[^\n]*removeRow\(actionCard\.index\)/,
        "remove button"
    );
    assert.match(removeButton, /icon:\s*"(?:delete|close)"/);

    const addButton = findComponentBlock(
        src,
        "PillButton",
        /onClicked:[^\n]*root\.addRow\(\)/,
        "add action button"
    );
    assert.match(addButton, /text:\s*"[^"]+"/);
    assert.match(addButton, /icon:\s*"add"/);

    assert.match(src, /No custom actions/i);
});

test("LauncherActionsCard binds global Config.launcher.actions, locks monitor scope and resets to defaults", () => {
    assert.ok(fs.existsSync(path.join(root, cardRel)), `${cardRel} should exist`);
    const src = read(cardRel);
    assert.ok(lineCount(src) <= 300, `${cardRel}: ${lineCount(src)} lines`);

    for (const imp of cardImports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${cardRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /global/i);
    assert.match(src, /title:\s*"Launcher actions"/);
    assert.match(src, /Empty list uses built-in default actions/);
    assert.doesNotMatch(src, /\bcfg\./, "launcher actions card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "launcher actions card is global-only");

    const actionsRow = rowBlock(src, "launcher.actions");
    assert.match(actionsRow, /id:\s*actionsRow\b/);
    assert.match(actionsRow, /Custom actions/i);

    const editor = findComponentBlock(
        src,
        "LauncherActionsEditor",
        /value:\s*Config\.launcher\.actions\b/,
        "launcher actions editor"
    );
    assert.match(editor, /interactive:\s*!\s*actionsRow\.scopeBlocked\b/);
    assert.match(editor, /onEdited:\s*list\s*=>\s*Config\.launcher\.actions\s*=\s*list/);
    assert.doesNotMatch(editor, /\bcfg\.launcher\.actions\b/);

    const resetButton = findComponentBlock(
        src,
        "PillButton",
        /onClicked:[^\s]*root\.resetActions\(\)|onClicked:[^\n]*resetActions\(\)/,
        "reset button"
    );
    assert.match(resetButton, /text:\s*"[^"]*[Rr]eset[^"]*"/);
    assert.match(resetButton, /interactive:\s*!\s*actionsRow\.scopeBlocked\b/);

    const resetBody = functionBody(src, "function resetActions(");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.match(
        resetBody,
        /Config\.launcher\.actions\s*=\s*JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.launcher\.actions\s*\)\s*\)/
    );
    assert.doesNotMatch(resetBody, /\bcfg\./);
});

test("LauncherPage mounts LauncherActionsCard, resets actions and search indexes actions controls", () => {
    const page = read(pageRel);
    assert.match(page, /\bLauncherActionsCard\s*\{[^}]*Layout\.fillWidth:\s*true/, "LauncherPage should mount LauncherActionsCard");
    assert.ok(
        page.indexOf("LauncherPrefixesCard") < page.indexOf("LauncherActionsCard"),
        "LauncherActionsCard should come after LauncherPrefixesCard"
    );
    assert.ok(
        page.indexOf("LauncherActionsCard") < page.indexOf("LauncherWallpaperCard"),
        "LauncherActionsCard should come before LauncherWallpaperCard"
    );
    const resetBody = functionBody(page, "function resetPage(): void");
    assert.match(resetBody, /Config\.launcher\.actions\s*=\s*defaults\.actions\s*;/);

    const search = loadLibrary(searchRel);
    const launcherEntries = search.entries.filter(entry => entry.page === "launcher");
    for (const [label, pattern] of [
        ["launcher actions", /launcher actions/i],
        ["custom action", /custom action/i],
        ["autocomplete", /autocomplete/i],
        ["setMode", /setMode/i]
    ]) {
        assert.ok(
            launcherEntries.some(entry => pattern.test(entry.title + " " + entry.description + " " + entry.keywords)),
            `no launcher search entry covers ${label}`
        );
    }
    for (const query of ["launcher actions", "custom action", "autocomplete", "setMode"]) {
        const results = search.find(query);
        assert.ok(results.some(entry => entry.page === "launcher"), `search '${query}' has no launcher result`);
    }

    const defaults = loadLibrary(defaultsRel).launcher;
    assert.deepEqual(defaults.actions, []);

    for (const rel of [editorRel, cardRel, pageRel, searchRel, editorsRel]) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const lines = lineCount(read(rel));
        assert.ok(lines <= 300, `${rel}: ${lines} lines`);
    }
});
