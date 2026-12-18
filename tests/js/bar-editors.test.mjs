import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const iconEditorRel = "quickshell/modules/settings/editors/IconRuleListEditor.qml";
const subsEditorRel = "quickshell/modules/settings/editors/TrayIconSubsEditor.qml";
const wsCardRel = "quickshell/modules/settings/pages/bar/BarWorkspaceAdvancedCard.qml";
const trayCardRel = "quickshell/modules/settings/pages/bar/BarTrayAdvancedCard.qml";
const pageRel = "quickshell/modules/settings/pages/BarPage.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const screenConfigRel = "quickshell/config/ScreenConfig.js";
const editorsRel = "quickshell/modules/settings/SettingsEditors.js";

const cardImports = [
    "QtQuick",
    "QtQuick\\.Layouts",
    "qs\\.components",
    "qs\\.config",
    "qs\\.services",
    "qs\\.modules\\.settings",
    "qs\\.modules\\.settings\\.editors"
];

const editorImports = [
    "QtQuick",
    "Quickshell",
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

function assertImports(src, rel, imports) {
    for (const imp of imports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);
}

function assertEditorContract(src, rel, fields, defaultIcon) {
    assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
    assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
    assertImports(src, rel, editorImports);
    assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);
    assert.match(src, /property\s+var\s+value\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+var\s+rows\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+bool\s+interactive\s*:\s*true/);
    assert.match(src, /signal\s+edited\s*\(\s*var\s+list\s*\)/);
    assert.match(src, /enabled:\s*root\.interactive\b/);
    assert.match(src, /opacity:\s*root\.interactive\s*\?/);
    assert.match(src, /Editors\.asArray\(/);

    const addDefaultsStart = src.indexOf("addDefaults");
    assert.ok(addDefaultsStart >= 0, `${rel}: missing addDefaults`);
    const addDefaults = blockAfter(src, addDefaultsStart + "addDefaults".length);
    for (const field of fields) {
        const expected = field === "icon" && defaultIcon ? 'icon:\\s*"image"' : `${field}:\\s*""`;
        assert.match(addDefaults, new RegExp(expected), `${rel}: addDefaults missing ${field}`);
    }

    const normalizeBody = functionBody(src, "function normalizeRow(");
    assert.match(normalizeBody, /row !== null && typeof row === "object" && !Array\.isArray\(row\)/);
    assert.match(normalizeBody, /Object\.keys\(source\)/);
    assert.match(normalizeBody, /copyValue\(/, "unknown fields must be deep-cloned");
    for (const field of fields) {
        assert.match(
            normalizeBody,
            new RegExp(`String\\(source\\.${field}\\)`),
            `${rel}: normalizeRow must coerce ${field} to a string`
        );
    }

    const copyBody = functionBody(src, "function copyValue(");
    assert.match(copyBody, /Array\.isArray\(value\)/);
    assert.match(copyBody, /JSON\.parse\(JSON\.stringify\(value\)\)/);

    const syncBody = functionBody(src, "function syncFromValue(");
    assert.match(syncBody, /Editors\.asArray\(root\.value\)/);
    assert.match(syncBody, /map\(row => normalizeRow\(row\)\)|map\(normalizeRow\)/);
    assert.match(syncBody, /JSON\.stringify\(next\)/);
    assert.match(syncBody, /JSON\.stringify\(root\.rows\)/);
    assert.match(syncBody, /root\.rows\s*=\s*next/);
    assert.match(src, /onValueChanged\s*:[\s\S]{0,140}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
    assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,120}syncFromValue/);

    const cloneBody = functionBody(src, "function cloneRows(");
    assert.match(cloneBody, /Editors\.asArray\(root\.rows\)/);
    assert.match(cloneBody, /copyValue\(/);
    const commitBody = functionBody(src, "function commit(");
    assert.match(commitBody, /root\.edited\(cloneRows\(\)\)|edited\(cloneRows\(\)\)/);

    const setFieldBody = functionBody(src, "function setField(");
    assert.match(setFieldBody, /if\s*\(\s*!root\.interactive/);
    assert.match(setFieldBody, /String\(text\)/);
    assert.match(setFieldBody, /root\.commit\(\)/);

    const addBody = functionBody(src, "function addRow(");
    assert.match(addBody, /if\s*\(\s*!root\.interactive\)/);
    assert.match(addBody, /cloneRows\(\)/);
    assert.match(addBody, /push\(normalizeRow\(root\.addDefaults\)\)/);
    assert.match(addBody, /root\.rows\s*=\s*copy/);
    assert.match(addBody, /root\.commit\(\)/);

    const removeBody = functionBody(src, "function removeRow(");
    assert.match(removeBody, /if\s*\(\s*!root\.interactive/);
    assert.match(removeBody, /cloneRows\(\)/);
    assert.match(removeBody, /splice\(/);
    assert.match(removeBody, /root\.rows\s*=\s*copy/);
    assert.match(removeBody, /root\.commit\(\)/);

    assert.doesNotMatch(src, /\broot\.value\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
    assert.doesNotMatch(src, /\broot\.value\s*\[[^\]]+\]\s*=/);
    assert.doesNotMatch(src, /\bvalue\.push\s*\(/);
}

function assertCardWithEditors(src, rel) {
    assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
    assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
    assertImports(src, rel, cardImports);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /title:\s*"[^"]+"/);
    assert.match(src, /subtitle:\s*"[^"]*global[^"]*"/i);
}

test("IconRuleListEditor exposes value/edited contract, normalizes rows safely and emits fresh copies", () => {
    const src = read(iconEditorRel);
    assertEditorContract(src, iconEditorRel, ["name", "regex", "flags", "icon"], true);
    assert.match(src, /No icon rules/i);
});

test("IconRuleListEditor renders draft-backed fields for name, regex, flags and icon plus remove/add controls", () => {
    const src = read(iconEditorRel);
    assert.ok(lineCount(src) <= 300, `${iconEditorRel}: ${lineCount(src)} lines`);
    assert.match(src, /Repeater\s*\{[\s\S]{0,140}model:\s*root\.rows\b/);
    assert.match(src, /required\s+property\s+var\s+modelData/);
    assert.match(src, /required\s+property\s+int\s+index/);

    const delegateId = /StyledRect\s*\{\s*id:\s*(\w+)/.exec(src);
    assert.ok(delegateId, "missing delegate StyledRect id");
    const delegate = delegateId[1];
    for (const [field, draft] of [
        ["name", "nameDraft"],
        ["regex", "regexDraft"],
        ["flags", "flagsDraft"],
        ["icon", "iconDraft"]
    ]) {
        assert.match(src, new RegExp(`property\\s+string\\s+${draft}:`), `missing ${draft}`);
        const block = findComponentBlock(
            src,
            "SettingTextField",
            new RegExp(`text:\\s*${delegate}\\.${draft}\\b`),
            `${field} field`
        );
        assert.match(
            block,
            new RegExp(`onEdited:[^\\n]*${delegate}\\.${draft}\\s*=\\s*value[^\\n]*root\\.setField\\(${delegate}\\.index,\\s*"${field}",\\s*value\\)`),
            `${field} field must update its draft and commit the field`
        );
    }

    const removeButton = findComponentBlock(
        src,
        "IconButton",
        new RegExp(`onClicked:[^\\n]*removeRow\\(${delegate}\\.index\\)`),
        "remove rule button"
    );
    assert.match(removeButton, /icon:\s*"(?:delete|close)"/);

    const addButton = findComponentBlock(
        src,
        "PillButton",
        /onClicked:[^\n]*root\.addRow\(\)/,
        "add rule button"
    );
    assert.match(addButton, /text:\s*"[^"]+"/);
    assert.match(addButton, /icon:\s*"add"/);
    assert.match(addButton, /interactive:\s*root\.interactive/);
});

test("TrayIconSubsEditor exposes value/edited contract, normalizes rows safely and emits fresh copies", () => {
    const src = read(subsEditorRel);
    assertEditorContract(src, subsEditorRel, ["id", "icon", "image"], false);
    assert.match(src, /No tray icon substitutions/i);
});

test("TrayIconSubsEditor renders draft-backed id, icon and image fields plus remove/add controls", () => {
    const src = read(subsEditorRel);
    assert.ok(lineCount(src) <= 300, `${subsEditorRel}: ${lineCount(src)} lines`);
    assert.match(src, /Repeater\s*\{[\s\S]{0,140}model:\s*root\.rows\b/);
    assert.match(src, /required\s+property\s+var\s+modelData/);
    assert.match(src, /required\s+property\s+int\s+index/);

    const delegateId = /StyledRect\s*\{\s*id:\s*(\w+)/.exec(src);
    assert.ok(delegateId, "missing delegate StyledRect id");
    const delegate = delegateId[1];
    for (const [field, draft] of [
        ["id", "idDraft"],
        ["icon", "iconDraft"],
        ["image", "imageDraft"]
    ]) {
        assert.match(src, new RegExp(`property\\s+string\\s+${draft}:`), `missing ${draft}`);
        const block = findComponentBlock(
            src,
            "SettingTextField",
            new RegExp(`text:\\s*${delegate}\\.${draft}\\b`),
            `${field} field`
        );
        assert.match(
            block,
            new RegExp(`onEdited:[^\\n]*${delegate}\\.${draft}\\s*=\\s*value[^\\n]*root\\.setField\\(${delegate}\\.index,\\s*"${field}",\\s*value\\)`),
            `${field} field must update its draft and commit the field`
        );
    }

    const removeButton = findComponentBlock(
        src,
        "IconButton",
        new RegExp(`onClicked:[^\\n]*removeRow\\(${delegate}\\.index\\)`),
        "remove substitution button"
    );
    assert.match(removeButton, /icon:\s*"(?:delete|close)"/);

    const addButton = findComponentBlock(
        src,
        "PillButton",
        /onClicked:[^\n]*root\.addRow\(\)/,
        "add substitution button"
    );
    assert.match(addButton, /text:\s*"[^"]+"/);
    assert.match(addButton, /icon:\s*"add"/);
    assert.match(addButton, /interactive:\s*root\.interactive/);
});

test("BarWorkspaceAdvancedCard scopes workspace display and label fields through cfg", () => {
    const src = read(wsCardRel);
    assertCardWithEditors(src, wsCardRel);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /WorkspaceFormat\.resolveDisplayType|resolveDisplayType/);
    assert.match(src, /dots|numbers/i);

    const displayOptions = optionsValues(src, "displayTypeOptions");
    assert.deepEqual(displayOptions.map(option => option.value), ["shapes", "icons", "text"]);
    for (const option of displayOptions)
        assert.ok(typeof option.label === "string" && option.label.length > 0, "display type option needs a label");
    assert.equal(displayOptions.some(option => option.value === "dots" || option.value === "numbers"), false,
        "dots and numbers come from legacy workspaceStyle, not displayType");

    const capitalisationOptions = optionsValues(src, "capitalisationOptions");
    assert.deepEqual(capitalisationOptions.map(option => option.value), ["preserve", "upper", "lower"]);
    for (const option of capitalisationOptions)
        assert.ok(typeof option.label === "string" && option.label.length > 0, "capitalisation option needs a label");

    for (const key of ["displayType", "specialDisplayType"]) {
        const row = rowBlock(src, `bar.workspaces.${key}`);
        assert.match(row, /label:\s*"[^"]+"/, `${key}: missing label`);
        assert.match(row, /description:\s*"[^"]+"/, `${key}: missing description`);
        assert.doesNotMatch(row, /\bConfig\./, `${key}: scoped row must not bind global Config`);
        const dropdown = findComponentBlock(
            row,
            "SettingDropdown",
            new RegExp(`current:\\s*cfg\\.bar\\.workspaces\\.${key}\\b`),
            `${key} dropdown`
        );
        assert.match(dropdown, /options:\s*root\.displayTypeOptions\b/);
        assert.match(dropdown, new RegExp(`onSelected:\\s*value\\s*=>\\s*cfg\\.bar\\.workspaces\\.${key}\\s*=\\s*value`));
    }
    assert.match(rowBlock(src, "bar.workspaces.displayType"), /Workspace style|workspaceStyle|legacy/i);

    for (const key of ["label", "occupiedLabel", "activeLabel"]) {
        const row = rowBlock(src, `bar.workspaces.${key}`);
        assert.match(row, /label:\s*"[^"]+"/, `${key}: missing label`);
        assert.match(row, /description:\s*"[^"]+"/, `${key}: missing description`);
        assert.doesNotMatch(row, /\bConfig\./, `${key}: scoped row must not bind global Config`);
        const field = findComponentBlock(
            row,
            "SettingTextField",
            new RegExp(`text:\\s*cfg\\.bar\\.workspaces\\.${key}\\b`),
            `${key} text field`
        );
        assert.match(field, new RegExp(`onEdited:\\s*value\\s*=>\\s*cfg\\.bar\\.workspaces\\.${key}\\s*=\\s*value`));
    }

    const capitalisationRow = rowBlock(src, "bar.workspaces.capitalisation");
    assert.match(capitalisationRow, /description:\s*"[^"]+"/);
    assert.doesNotMatch(capitalisationRow, /\bConfig\./);
    const capitalisationDropdown = findComponentBlock(
        capitalisationRow,
        "SettingDropdown",
        /current:\s*cfg\.bar\.workspaces\.capitalisation\b/,
        "capitalisation dropdown"
    );
    assert.match(capitalisationDropdown, /options:\s*root\.capitalisationOptions\b/);
    assert.match(capitalisationDropdown, /onSelected:\s*value\s*=>\s*cfg\.bar\.workspaces\.capitalisation\s*=\s*value/);

    for (const key of ["displayType", "specialDisplayType", "label", "occupiedLabel", "activeLabel", "capitalisation"])
        assert.doesNotMatch(src, new RegExp(`Config\\.bar\\.workspaces\\.${key}\\b`), `${key} must write cfg only`);
});

test("BarWorkspaceAdvancedCard keeps ignored tags and icon rules global-only with scope paths and editors", () => {
    const src = read(wsCardRel);

    const ignoredRow = rowBlock(src, "bar.workspaces.ignoredTags");
    assert.match(ignoredRow, /id:\s*ignoredTagsRow\b/);
    assert.match(ignoredRow, /label:\s*"[^"]+"/);
    assert.match(ignoredRow, /description:\s*"[^"]+"/);
    assert.match(ignoredRow, /trailing\s+\*/i);
    assert.doesNotMatch(ignoredRow, /\bcfg\./);
    const ignoredEditor = findComponentBlock(
        src,
        "StringListEditor",
        /value:\s*Config\.bar\.workspaces\.ignoredTags\b/,
        "ignored tags editor"
    );
    assert.match(ignoredEditor, /interactive:\s*!\s*ignoredTagsRow\.scopeBlocked\b/);
    assert.match(ignoredEditor, /onEdited:\s*list\s*=>\s*Config\.bar\.workspaces\.ignoredTags\s*=\s*list/);
    assert.doesNotMatch(ignoredEditor, /\bcfg\./);

    for (const [key, rowId, pattern] of [
        ["workspaceIcons", "workspaceIconsRow", /workspace names/i],
        ["specialWorkspaceIcons", "specialWorkspaceIconsRow", /special workspace/i],
        ["windowIcons", "windowIconsRow", /window app ids|app ids/i]
    ]) {
        const row = rowBlock(src, `bar.workspaces.${key}`);
        assert.match(row, new RegExp(`id:\\s*${rowId}\\b`), `${key}: missing row id`);
        assert.match(row, /label:\s*"[^"]+"/);
        assert.match(row, /description:\s*"[^"]+"/);
        assert.match(row, pattern, `${key}: description should explain matching target`);
        assert.match(row, /icon/i, `${key}: description should mention required icon`);
        assert.match(row, /regex/i, `${key}: description should mention regex`);
        assert.match(row, /flags/i, `${key}: description should mention flags`);
        assert.match(row, /exact/i, `${key}: description should mention exact name matching`);
        assert.doesNotMatch(row, /\bcfg\./, `${key}: global-only row must not bind scoped cfg`);

        const editor = findComponentBlock(
            src,
            "IconRuleListEditor",
            new RegExp(`value:\\s*Config\\.bar\\.workspaces\\.${key}\\b`),
            `${key} editor`
        );
        assert.match(editor, new RegExp(`interactive:\\s*!\\s*${rowId}\\.scopeBlocked\\b`));
        assert.match(editor, new RegExp(`onEdited:\\s*list\\s*=>\\s*Config\\.bar\\.workspaces\\.${key}\\s*=\\s*list`));
    }

    for (const key of ["ignoredTags", "workspaceIcons", "specialWorkspaceIcons", "windowIcons"])
        assert.doesNotMatch(src, new RegExp(`cfg\\.bar\\.workspaces\\.${key}\\b`), `${key} is global-only`);
});

test("BarTrayAdvancedCard binds global-only tray lists, locks monitor scope and uses correct editors", () => {
    const src = read(trayCardRel);
    assertCardWithEditors(src, trayCardRel);
    assert.match(src, /global/i);
    assert.doesNotMatch(src, /\bcfg\./, "tray advanced card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "tray advanced card is global-only");

    const subsRow = rowBlock(src, "bar.tray.iconSubs");
    assert.match(subsRow, /id:\s*iconSubsRow\b/);
    assert.match(subsRow, /label:\s*"[^"]+"/);
    assert.match(subsRow, /description:\s*"[^"]+"/);
    assert.match(subsRow, /\bid\b/i);
    assert.match(subsRow, /\bicon\b/i);
    assert.match(subsRow, /\bimage\b/i);
    assert.match(subsRow, /takes priority over icon|image.*priority|image wins/i);
    assert.doesNotMatch(subsRow, /\bcfg\./);

    const subsEditor = findComponentBlock(
        src,
        "TrayIconSubsEditor",
        /value:\s*Config\.bar\.tray\.iconSubs\b/,
        "tray icon substitutions editor"
    );
    assert.match(subsEditor, /interactive:\s*!\s*iconSubsRow\.scopeBlocked\b/);
    assert.match(subsEditor, /onEdited:\s*list\s*=>\s*Config\.bar\.tray\.iconSubs\s*=\s*list/);
    assert.doesNotMatch(subsEditor, /\bcfg\./);

    const hiddenRow = rowBlock(src, "bar.tray.hiddenIcons");
    assert.match(hiddenRow, /id:\s*hiddenIconsRow\b/);
    assert.match(hiddenRow, /label:\s*"[^"]+"/);
    assert.match(hiddenRow, /description:\s*"[^"]+"/);
    assert.match(hiddenRow, /tray item id/i);
    assert.doesNotMatch(hiddenRow, /\bcfg\./);

    const hiddenEditor = findComponentBlock(
        src,
        "StringListEditor",
        /value:\s*Config\.bar\.tray\.hiddenIcons\b/,
        "hidden tray icons editor"
    );
    assert.match(hiddenEditor, /interactive:\s*!\s*hiddenIconsRow\.scopeBlocked\b/);
    assert.match(hiddenEditor, /onEdited:\s*list\s*=>\s*Config\.bar\.tray\.hiddenIcons\s*=\s*list/);
    assert.doesNotMatch(hiddenEditor, /\bcfg\./);
});

test("BarPage mounts advanced cards in order and resetPage restores global lists from fresh Defaults arrays", () => {
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);
    const order = [
        "BarLayoutCard",
        "BarBehaviourCard",
        "BarModulesCard",
        "BarWorkspacesCard",
        "BarWorkspaceAdvancedCard",
        "BarActiveWindowCard",
        "BarTrayCard",
        "BarTrayAdvancedCard",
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
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./);
    assert.match(resetBody, /JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.bar\s*\)\s*\)/);
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/);

    const defaults = loadLibrary(defaultsRel).bar;
    assert.equal(defaults.workspaces.displayType, "shapes");
    assert.equal(defaults.workspaces.specialDisplayType, "icons");
    assert.equal(defaults.workspaces.capitalisation, "preserve");
    for (const key of ["workspaceIcons", "specialWorkspaceIcons", "windowIcons", "ignoredTags"])
        assert.ok(Array.isArray(defaults.workspaces[key]), `Defaults.bar.workspaces.${key} should be an array`);
    for (const key of ["iconSubs", "hiddenIcons"])
        assert.ok(Array.isArray(defaults.tray[key]), `Defaults.bar.tray.${key} should be an array`);

    for (const pathName of [
        "workspaces.displayType",
        "workspaces.specialDisplayType",
        "workspaces.label",
        "workspaces.occupiedLabel",
        "workspaces.activeLabel",
        "workspaces.capitalisation"
    ]) {
        const escaped = pathName.split(".").map(escapeRegex).join("\\.");
        assert.match(
            resetBody,
            new RegExp(`Config\\.bar\\.${escaped}\\s*=\\s*defaults\\.${escaped}\\s*;`),
            `resetPage missing bar.${pathName}`
        );
    }
    for (const pathName of [
        "workspaces.workspaceIcons",
        "workspaces.specialWorkspaceIcons",
        "workspaces.windowIcons",
        "workspaces.ignoredTags",
        "tray.iconSubs",
        "tray.hiddenIcons"
    ]) {
        const escaped = pathName.split(".").map(escapeRegex).join("\\.");
        assert.match(
            resetBody,
            new RegExp(`Config\\.bar\\.${escaped}\\s*=\\s*defaults\\.${escaped}\\.slice\\(\\)\\s*;`),
            `resetPage must restore a fresh array for bar.${pathName}`
        );
    }
});

test("scope metadata marks global-only advanced workspace and tray lists while keeping display fields per monitor", () => {
    const screenConfig = loadLibrary(screenConfigRel);
    for (const pathName of [
        "bar.workspaces.ignoredTags",
        "bar.workspaces.workspaceIcons",
        "bar.workspaces.specialWorkspaceIcons",
        "bar.workspaces.windowIcons",
        "bar.tray.iconSubs",
        "bar.tray.hiddenIcons"
    ])
        assert.equal(screenConfig.isGlobalOnly(pathName), true, `${pathName} must be global-only`);

    for (const pathName of [
        "bar.workspaces.displayType",
        "bar.workspaces.specialDisplayType",
        "bar.workspaces.label",
        "bar.workspaces.occupiedLabel",
        "bar.workspaces.activeLabel",
        "bar.workspaces.capitalisation"
    ])
        assert.equal(screenConfig.isGlobalOnly(pathName), false, `${pathName} must stay per-monitor`);
});

test("catalog, loader, search and defaults stay consistent for advanced bar editors and files stay within 300 lines", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const barPage = catalog.find(entry => entry.id === "bar");
    assert.ok(barPage, "catalog missing bar page");
    assert.equal(barPage.perScreen, true);
    assert.equal(barPage.implemented, true);
    assert.ok(barPage.keywords.length > 0);

    const loader = read(loaderRel);
    const match = /case\s+"bar":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing bar case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*BarPage\\s*\\{\\s*\\}`),
        "bar loader case must map to BarPage"
    );

    const search = loadLibrary(searchRel);
    const barEntries = search.entries.filter(entry => entry.page === "bar");
    for (const [label, pattern] of [
        ["workspace display type", /workspace display type|displayType/i],
        ["special workspace display type", /special.*display type/i],
        ["workspace labels", /workspace labels|occupiedLabel/i],
        ["capitalisation", /capitalisation|capitalization/i],
        ["ignored window tags", /ignored.*tags/i],
        ["workspace icon rules", /workspace icon rules|workspaceIcons/i],
        ["tray icon substitutions", /tray icon substitutions|iconSubs/i],
        ["hidden tray icons", /hidden tray icons|hiddenIcons/i]
    ]) {
        assert.ok(
            barEntries.some(entry => pattern.test(entry.title + " " + entry.description + " " + entry.keywords)),
            `no bar search entry covers ${label}`
        );
    }
    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
    for (const query of [
        "display type", "special display type", "workspace labels", "capitalisation",
        "ignored tags", "workspace icon rules", "tray icon substitutions", "hidden tray icons"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "bar"), `search '${query}' has no bar result`);
    }

    for (const rel of [
        iconEditorRel, subsEditorRel, wsCardRel, trayCardRel, pageRel,
        searchRel, pagesRel, editorsRel
    ]) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const lines = lineCount(read(rel));
        assert.ok(lines <= 300, `${rel}: ${lines} lines`);
    }
});
