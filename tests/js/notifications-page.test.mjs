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
const pageRel = "quickshell/modules/settings/pages/NotificationsPage.qml";
const cardsDir = "quickshell/modules/settings/pages/notifications";
const toastRel = `${cardsDir}/NotificationToastCard.qml`;
const policyRel = `${cardsDir}/NotificationPolicyCard.qml`;
const groupingRel = `${cardsDir}/NotificationGroupingCard.qml`;
const cardRels = [toastRel, policyRel, groupingRel];
const allRels = [pageRel, ...cardRels];

const allKeys = [
    "position",
    "timeoutMs",
    "doNotDisturb",
    "expire",
    "fullscreen",
    "fullscreenExpireTimeout",
    "actionOnClick",
    "clearThreshold",
    "expandThreshold",
    "groupPreviewNum",
    "openExpanded"
];

const globalOnlyKeys = [
    "timeoutMs",
    "doNotDisturb",
    "expire",
    "fullscreen",
    "fullscreenExpireTimeout",
    "actionOnClick"
];

const scopedKeys = [
    "position",
    "clearThreshold",
    "expandThreshold",
    "groupPreviewNum",
    "openExpanded"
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

const cardImports = ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"];

test("catalog registers notifications as a per-screen Shell page before session", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);
    const page = catalog.find(entry => entry.id === "notifications");

    assert.ok(page, "catalog missing notifications page");
    assert.equal(page.perScreen, true);
    assert.equal(page.section, "Shell");
    assert.equal(page.implemented, true);
    assert.notEqual(page.resettable, false);
    assert.ok(ids.indexOf("notifications") > ids.indexOf("osd"), "notifications must come after osd");
    assert.ok(ids.indexOf("notifications") < ids.indexOf("session"), "notifications must come before session");

    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof page[field] === "string" && page[field].length > 0, `notifications: ${field} must not be empty`);
    assert.match(page.keywords, /expire/i);
    assert.match(page.keywords, /fullscreen/i);
    assert.match(page.keywords, /group/i);
    assert.match(page.keywords, /action/i);
});

test("loader maps notifications to NotificationsPage and search indexes all new controls", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);
    const loader = read(loaderRel);

    const match = /case\s+"notifications":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing notifications case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*NotificationsPage\\s*\\{\\s*\\}`),
        "notifications loader case must map to NotificationsPage"
    );

    const entries = search.entries.filter(entry => entry.page === "notifications");
    assert.ok(entries.length >= 10, `expected existing and new notifications search entries, found ${entries.length}`);
    for (const [label, pattern] of [
        ["expire", /expire/i],
        ["fullscreen", /fullscreen/i],
        ["grouping", /group/i],
        ["action on click", /action/i],
        ["swipe clear threshold", /swipe/i],
        ["expand threshold", /expand/i],
        ["group preview", /preview/i],
        ["open expanded", /expanded/i]
    ]) {
        assert.ok(
            entries.some(entry => pattern.test(entry.title + " " + entry.description + " " + entry.keywords)),
            `no notifications search entry covers ${label}`
        );
    }

    for (const query of [
        "toast", "position", "timeout", "do not disturb", "expire", "fullscreen",
        "action click", "swipe", "clear threshold", "expand", "group preview",
        "open expanded", "grouping"
    ]) {
        const results = search.find(query, catalog);
        assert.ok(results.some(entry => entry.page === "notifications"), `search '${query}' has no notifications result`);
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("defaults and scope classification cover every notifications key", () => {
    const defaults = loadLibrary(defaultsRel).notifications;
    assert.deepEqual(Object.keys(defaults).sort(), [...allKeys].sort());
    assert.equal(defaults.position, "top-right");
    assert.equal(defaults.timeoutMs, 6000);
    assert.equal(defaults.doNotDisturb, false);
    assert.equal(defaults.expire, true);
    assert.equal(defaults.fullscreen, "on");
    assert.equal(defaults.fullscreenExpireTimeout, 2000);
    assert.equal(defaults.actionOnClick, false);
    assert.equal(defaults.clearThreshold, 0.3);
    assert.equal(defaults.expandThreshold, 20);
    assert.equal(defaults.groupPreviewNum, 3);
    assert.equal(defaults.openExpanded, false);

    const screenConfig = loadLibrary(screenConfigRel);
    for (const key of globalOnlyKeys) {
        assert.equal(screenConfig.isGlobalOnly(`notifications.${key}`), true, `notifications.${key} must be global-only`);
        assert.equal(screenConfig.isObjectPath(`notifications.${key}`), false, `notifications.${key} must be a leaf path`);
    }
    for (const key of scopedKeys) {
        assert.equal(screenConfig.isGlobalOnly(`notifications.${key}`), false, `notifications.${key} must be per-monitor`);
        assert.equal(screenConfig.isObjectPath(`notifications.${key}`), false, `notifications.${key} must be a leaf path`);
    }
});

test("NotificationsPage mounts the three scoped cards and resets all defaults atomically in global scope", () => {
    assert.ok(fs.existsSync(path.join(root, pageRel)), `${pageRel} should exist`);
    const src = read(pageRel);
    assert.ok(lineCount(src) <= 300, `${pageRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${pageRel}: missing ${imp} import`);
    assert.match(src, /^import "notifications"\s*$/m);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    for (const card of ["NotificationToastCard", "NotificationPolicyCard", "NotificationGroupingCard"])
        assert.match(src, new RegExp(`\\b${card}\\s*\\{[^}]*Layout\\.fillWidth:\\s*true`), `missing ${card}`);

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.doesNotMatch(resetBody, /Config\.notifications\s*=/);
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/, "resetPage must complete synchronously");
    assert.doesNotMatch(src, /\bTimer\s*\{/, "NotificationsPage must not own a reset Timer");

    for (const key of allKeys) {
        assert.match(
            resetBody,
            new RegExp(`Config\\.notifications\\.${key}\\s*=\\s*Defaults\\.notifications\\.${key}\\s*;`),
            `resetPage missing notifications.${key}`
        );
    }
});

test("NotificationToastCard keeps toast subtitle and binds scoped position with global timeout and DND rows", () => {
    assert.ok(fs.existsSync(path.join(root, toastRel)), `${toastRel} should exist`);
    const src = read(toastRel);
    assert.ok(lineCount(src) <= 300, `${toastRel}: ${lineCount(src)} lines`);

    for (const imp of cardImports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${toastRel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.match(src, /title:\s*"Notification toasts"/);
    assert.match(src, /subtitle:\s*"[^"]*Toasts grow out of the chosen frame corner with flares/);

    for (const option of optionsValues(src, "positions")) {
        for (const key of ["value", "label"])
            assert.ok(typeof option[key] === "string" && option[key].length > 0, `position option missing ${key}`);
    }
    assert.deepEqual(optionsValues(src, "positions").map(option => option.value), [
        "top-right", "top-left", "bottom-right", "bottom-left"
    ]);

    const positionRow = rowBlock(src, "notifications.position");
    findComponentBlock(positionRow, "SettingDropdown", /current:\s*cfg\.notifications\.position\b/, "toast position dropdown");
    assert.match(positionRow, /options:\s*root\.positions\b/);
    assert.match(positionRow, /onSelected:\s*\w+\s*=>\s*cfg\.notifications\.position\s*=\s*\w+/);
    assert.doesNotMatch(positionRow, /Config\.notifications\.position\b/);
    assert.match(positionRow, /Toast position|Toast corner/);

    const timeoutRow = rowBlock(src, "notifications.timeoutMs");
    assert.match(timeoutRow, /"Auto-dismiss timeout"/);
    assert.match(timeoutRow, /"Time before a toast hides itself\. Apps can override this value\."/);
    assertSliderRange(timeoutRow, "notifications.timeoutMs", 1, 15, 1);
    const timeoutSlider = blockAfter(timeoutRow, timeoutRow.indexOf("SettingsSlider"));
    assert.match(timeoutSlider, /value:\s*Config\.notifications\.timeoutMs\s*\/\s*1000\b/);
    assert.match(timeoutSlider, /suffix:\s*" s"/);
    assert.match(timeoutRow, /onMoved:\s*value\s*=>\s*Config\.notifications\.timeoutMs\s*=\s*Math\.round\(value\s*\*\s*1000\)/);
    assert.doesNotMatch(timeoutRow, /\bcfg\.notifications\.timeoutMs\b/);

    const dndRow = rowBlock(src, "notifications.doNotDisturb");
    assert.match(dndRow, /"Do not disturb"/);
    assert.match(dndRow, /Suppress toast popups/);
    findComponentBlock(dndRow, "M3Switch", /checked:\s*Config\.notifications\.doNotDisturb\b/, "do not disturb switch");
    assert.match(dndRow, /onToggled:\s*checked\s*=>\s*Config\.notifications\.doNotDisturb\s*=\s*checked/);
    assert.doesNotMatch(dndRow, /\bcfg\.notifications\.doNotDisturb\b/);
});

test("NotificationPolicyCard keeps all popup policy rows global-only with fullscreen on/off options", () => {
    assert.ok(fs.existsSync(path.join(root, policyRel)), `${policyRel} should exist`);
    const src = read(policyRel);
    assert.ok(lineCount(src) <= 300, `${policyRel}: ${lineCount(src)} lines`);

    for (const imp of cardImports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${policyRel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /global/i, "policy card should explain its rows are global-only");
    assert.doesNotMatch(src, /\bcfg\./, "policy card must not bind a scoped cfg proxy");
    assert.doesNotMatch(src, /SettingsScope\.config/, "policy card is global-only");

    const fullscreenOptions = optionsValues(src, "fullscreenOptions");
    assert.deepEqual(fullscreenOptions.map(option => option.value), ["on", "off"]);
    for (const option of fullscreenOptions)
        assert.ok(typeof option.label === "string" && option.label.length > 0, "fullscreen option needs a label");

    const expireRow = rowBlock(src, "notifications.expire");
    findComponentBlock(expireRow, "M3Switch", /checked:\s*Config\.notifications\.expire\b/, "expire switch");
    assert.match(expireRow, /onToggled:\s*checked\s*=>\s*Config\.notifications\.expire\s*=\s*checked/);
    assert.match(expireRow, /expire|dismiss/i);

    const fullscreenRow = rowBlock(src, "notifications.fullscreen");
    findComponentBlock(fullscreenRow, "SettingDropdown", /current:\s*Config\.notifications\.fullscreen\b/, "fullscreen dropdown");
    assert.match(fullscreenRow, /options:\s*root\.fullscreenOptions\b/);
    assert.match(fullscreenRow, /onSelected:\s*\w+\s*=>\s*Config\.notifications\.fullscreen\s*=\s*\w+/);

    const fullscreenTimeoutRow = rowBlock(src, "notifications.fullscreenExpireTimeout");
    assertSliderRange(fullscreenTimeoutRow, "notifications.fullscreenExpireTimeout", 500, 10000, 100);
    const fullscreenTimeoutSlider = blockAfter(fullscreenTimeoutRow, fullscreenTimeoutRow.indexOf("SettingsSlider"));
    assert.match(fullscreenTimeoutSlider, /value:\s*Config\.notifications\.fullscreenExpireTimeout\b/);
    assert.match(fullscreenTimeoutSlider, /suffix:\s*" ms"/);
    assert.match(fullscreenTimeoutRow, /onMoved:\s*value\s*=>\s*Config\.notifications\.fullscreenExpireTimeout\s*=\s*Math\.round\(value\)/);

    const actionRow = rowBlock(src, "notifications.actionOnClick");
    findComponentBlock(actionRow, "M3Switch", /checked:\s*Config\.notifications\.actionOnClick\b/, "action on click switch");
    assert.match(actionRow, /onToggled:\s*checked\s*=>\s*Config\.notifications\.actionOnClick\s*=\s*checked/);
    assert.match(actionRow, /left/i);
    assert.match(actionRow, /action/i);
});

test("NotificationGroupingCard binds every sidebar grouping and gesture key through cfg", () => {
    assert.ok(fs.existsSync(path.join(root, groupingRel)), `${groupingRel} should exist`);
    const src = read(groupingRel);
    assert.ok(lineCount(src) <= 300, `${groupingRel}: ${lineCount(src)} lines`);

    for (const imp of cardImports)
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${groupingRel}: missing ${imp} import`);
    assert.match(src, /\bCard\s*\{/);
    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);
    assert.doesNotMatch(src, /Config\.notifications\./, "grouping card must not write global Config directly");

    const clearRow = rowBlock(src, "notifications.clearThreshold");
    assertSliderRange(clearRow, "notifications.clearThreshold", 0.05, 1, 0.05);
    const clearSlider = blockAfter(clearRow, clearRow.indexOf("SettingsSlider"));
    assert.match(clearSlider, /value:\s*cfg\.notifications\.clearThreshold\b/);
    assert.match(clearRow, /onMoved:\s*value\s*=>\s*cfg\.notifications\.clearThreshold\s*=\s*value/);

    const expandRow = rowBlock(src, "notifications.expandThreshold");
    assertSliderRange(expandRow, "notifications.expandThreshold", 1, 200, 1);
    const expandSlider = blockAfter(expandRow, expandRow.indexOf("SettingsSlider"));
    assert.match(expandSlider, /value:\s*cfg\.notifications\.expandThreshold\b/);
    assert.match(expandSlider, /suffix:\s*" px"/);
    assert.match(expandRow, /onMoved:\s*value\s*=>\s*cfg\.notifications\.expandThreshold\s*=\s*Math\.round\(value\)/);

    const previewRow = rowBlock(src, "notifications.groupPreviewNum");
    assertSliderRange(previewRow, "notifications.groupPreviewNum", 1, 10, 1);
    const previewSlider = blockAfter(previewRow, previewRow.indexOf("SettingsSlider"));
    assert.match(previewSlider, /value:\s*cfg\.notifications\.groupPreviewNum\b/);
    assert.match(previewRow, /onMoved:\s*value\s*=>\s*cfg\.notifications\.groupPreviewNum\s*=\s*Math\.round\(value\)/);

    const expandedRow = rowBlock(src, "notifications.openExpanded");
    findComponentBlock(expandedRow, "M3Switch", /checked:\s*cfg\.notifications\.openExpanded\b/, "open expanded switch");
    assert.match(expandedRow, /onToggled:\s*checked\s*=>\s*cfg\.notifications\.openExpanded\s*=\s*checked/);
});

test("combined cards cover every notification key with the right scope binding and stay within 300 lines", () => {
    const combined = cardRels.map(read).join("\n");

    for (const key of allKeys) {
        const scopePath = `notifications.${key}`;
        assert.match(combined, new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`), `missing scopePath ${scopePath}`);
        assert.equal(
            (combined.match(new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`, "g")) || []).length,
            1,
            `duplicate scopePath ${scopePath}`
        );
    }

    for (const key of globalOnlyKeys) {
        assert.match(combined, new RegExp(`Config\\.notifications\\.${key}\\b`), `global-only key must bind Config: ${key}`);
        assert.doesNotMatch(combined, new RegExp(`cfg\\.notifications\\.${key}\\b`), `global-only key must not bind cfg: ${key}`);
    }
    for (const key of scopedKeys) {
        assert.match(combined, new RegExp(`cfg\\.notifications\\.${key}\\b`), `scoped key must bind cfg: ${key}`);
        assert.doesNotMatch(combined, new RegExp(`Config\\.notifications\\.${key}\\b`), `scoped key must not bind Config directly: ${key}`);
    }

    const files = [...allRels, pagesRel, searchRel];
    for (const rel of files) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
    }
});
