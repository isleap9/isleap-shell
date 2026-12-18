import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const pageRel = "quickshell/modules/settings/pages/TokensPage.qml";
const cards = {
    radii: "quickshell/modules/settings/pages/tokens/RadiiCard.qml",
    spacing: "quickshell/modules/settings/pages/tokens/SpacingCard.qml",
    typography: "quickshell/modules/settings/pages/tokens/TypographyCard.qml",
    motion: "quickshell/modules/settings/pages/tokens/MotionTokensCard.qml"
};
const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const contentRel = "quickshell/modules/settings/SettingsContent.qml";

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

const tokens = loadLibrary("quickshell/config/Tokens.js");

test("tokens page and cards exist, stay within 300 lines and render with window tokens", () => {
    const rels = [pageRel, ...Object.values(cards)];
    for (const rel of rels) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
        for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services"])
            assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);
        assert.match(src, /readonly\s+property\s+var\s+screenTokens\s*:\s*Appearance\.forScreen\(QsWindow\.window/, `${rel}: missing screenTokens`);
        assert.doesNotMatch(src, /Appearance\.(?:fonts|radii|spacing)\./, `${rel}: uses global tokens`);
    }

    const page = read(pageRel);
    assert.match(page, /^import "tokens"\s*$/m);
    for (const card of ["RadiiCard", "SpacingCard", "TypographyCard", "MotionTokensCard"])
        assert.match(page, new RegExp(`${card}\\s*\\{`), `TokensPage missing ${card}`);
});

test("catalog and loader register tokens as a per-screen Appearance page after animations", () => {
    const pages = loadLibrary(pagesRel).pages;
    assert.ok(Array.isArray(pages), "SettingsPages.js must define pages");
    const tokensPage = pages.find(page => page.id === "tokens");
    assert.ok(tokensPage, "SettingsPages.js missing tokens page");
    assert.equal(tokensPage.perScreen, true);
    assert.equal(tokensPage.section, "Appearance");
    assert.equal(tokensPage.implemented, true);
    assert.notEqual(tokensPage.resettable, false);
    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof tokensPage[field] === "string" && tokensPage[field].length > 0, `tokens: ${field} must not be empty`);

    const ids = pages.map(page => page.id);
    for (const id of ["appearance", "wallpaper", "animations", "bar", "monitors", "drawers", "notifications",
        "launcher", "dashboard", "files", "services", "keybinds", "cli", "about"])
        assert.ok(ids.includes(id), `catalog lost existing page ${id}`);
    assert.ok(ids.indexOf("tokens") > ids.indexOf("animations"), "tokens must come after animations");
    assert.ok(ids.indexOf("tokens") < ids.indexOf("bar"), "tokens must stay in the Appearance group");

    const loader = read(loaderRel);
    const match = /case\s+"tokens":\s*return\s+(\w+)\s*;/.exec(loader);
    assert.ok(match, "SettingsPageLoader missing tokens case");
    assert.match(
        loader,
        new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*TokensPage\\s*\\{\\s*\\}`),
        "tokens loader case must map to TokensPage"
    );
});

test("TokensPage clears global token overrides and resets fonts in resetPage and surfaces global load errors", () => {
    const src = read(pageRel);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/);
    assert.match(resetBody, /Config\.appearance\.fontUi\s*=\s*Defaults\.appearance\.fontUi\s*;/);
    assert.match(resetBody, /Config\.appearance\.fontMono\s*=\s*Defaults\.appearance\.fontMono\s*;/);
    assert.match(resetBody, /Appearance\.resetScreen\(""\)/);
    const batchBody = blockAfter(resetBody, resetBody.indexOf("Config.batchUpdate("));
    assert.match(batchBody, /Appearance\.resetScreen\(""\)/);
    assert.doesNotMatch(resetBody, /resetMonitor\s*\(/, "monitor reset belongs to the shared header");
    const defaults = loadLibrary("quickshell/modules/settings/SettingsDefaults.js").appearance;
    assert.equal(defaults.fontUi, "Rubik");
    assert.equal(defaults.fontMono, "JetBrains Mono");

    // Monitor reset stays wired through the shared content header path.
    const content = read(contentRel);
    assert.match(content, /SettingsScope\.resetMonitor\(\)/);

    // In Global scope a malformed tokens.json is surfaced on the page.
    assert.match(src, /Appearance\.loadError\.length\s*>\s*0/);
    assert.match(src, /!SettingsScope\.isScreen\s*&&\s*Appearance\.loadError/);
    assert.match(src, /tokens\.json/);
    assert.match(src, /Colors\.error_container/);
    assert.match(src, /MaterialIcon\s*\{[\s\S]*?icon:\s*"warning"/);
});

test("radii and spacing cards scope each token with sliders and live previews", () => {
    assert.equal(tokens.radiiKeys.length, 7);
    assert.equal(tokens.spacingKeys.length, 6);

    const radii = read(cards.radii);
    for (const key of tokens.radiiKeys)
        assert.ok(radii.includes(`"${key}"`), `RadiiCard missing key ${key}`);
    assert.match(radii, /scopeKind:\s*"token"/);
    assert.match(radii, /scopePath:\s*"radii\."\s*\+/);
    assert.match(radii, /SettingsScope\.tokenValue\(/);
    assert.match(radii, /SettingsScope\.setToken\(/);
    assert.match(radii, /SettingsSlider\s*\{/);
    assert.match(radii, /minimum:\s*0/);
    assert.match(radii, /maximum:\s*64/);
    assert.match(radii, /step:\s*1/);
    assert.match(radii, /SettingsScope\.config\.appearance\.frameRadius/);
    assert.match(radii, /Bar/);
    assert.match(radii, /StyledRect\s*\{[\s\S]*?radius:\s*Math\.min\(root\.valueFor\(/, "RadiiCard needs a live shape preview");

    const spacing = read(cards.spacing);
    for (const key of tokens.spacingKeys)
        assert.ok(spacing.includes(`"${key}"`), `SpacingCard missing key ${key}`);
    assert.match(spacing, /scopeKind:\s*"token"/);
    assert.match(spacing, /scopePath:\s*"spacing\."\s*\+/);
    assert.match(spacing, /SettingsScope\.tokenValue\(/);
    assert.match(spacing, /SettingsScope\.setToken\(/);
    assert.match(spacing, /SettingsSlider\s*\{/);
    assert.match(spacing, /minimum:\s*0/);
    assert.match(spacing, /maximum:\s*64/);
    assert.match(spacing, /step:\s*1/);
    assert.match(spacing, /StyledRect\s*\{[\s\S]*?Layout\.preferredHeight:[\s\S]*?SettingsScope\.tokenValue\("spacing\."/, "SpacingCard needs a live spacing preview");
});

test("typography card edits scoped font families and every size and weight token", () => {
    assert.equal(tokens.sizeFontKeys.length, 7);
    assert.equal(tokens.weightFontKeys.length, 3);

    const typo = read(cards.typography);
    for (const key of [...tokens.sizeFontKeys, ...tokens.weightFontKeys])
        assert.ok(typo.includes(`"${key}"`), `TypographyCard missing key ${key}`);
    assert.match(typo, /scopeKind:\s*"config"/);
    assert.match(typo, /scopePath:\s*"appearance\.fontUi"/);
    assert.match(typo, /scopePath:\s*"appearance\.fontMono"/);
    assert.match(typo, /SettingsScope\.config\.appearance\.fontUi\s*=/);
    assert.match(typo, /SettingsScope\.config\.appearance\.fontMono\s*=/);
    assert.match(typo, /SettingTextField\s*\{/);
    assert.match(typo, /scopeKind:\s*"token"/);
    assert.match(typo, /scopePath:\s*"fonts\."\s*\+/);
    assert.match(typo, /SettingsScope\.tokenValue\(/);
    assert.match(typo, /SettingsScope\.setToken\(/);
    assert.match(typo, /SettingsSlider\s*\{/);
    assert.match(typo, /minimum:\s*8/);
    assert.match(typo, /maximum:\s*200/);
    assert.match(typo, /step:\s*1/);
    assert.match(typo, /minimum:\s*100/);
    assert.match(typo, /maximum:\s*900/);
    assert.match(typo, /step:\s*100/);
    assert.match(typo, /font\.family:\s*String\(SettingsScope\.config\.appearance\.fontUi/);
    assert.match(typo, /font\.family:\s*String\(SettingsScope\.config\.appearance\.fontMono/);
});

test("motion tokens card lists durations and curves, validates curve edits and relies on SettingRow locking", () => {
    assert.equal(tokens.durationKeys.length, 10);
    assert.equal(tokens.curveKeys.length, 12);

    const motion = read(cards.motion);
    for (const key of tokens.durationKeys)
        assert.ok(motion.includes(`"${key}"`), `MotionTokensCard missing duration ${key}`);
    for (const key of tokens.curveKeys)
        assert.ok(motion.includes(`"${key}"`), `MotionTokensCard missing curve ${key}`);
    assert.match(motion, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);
    assert.match(motion, /"anim\."\s*\+/);
    assert.match(motion, /"anim\.curves\."\s*\+/);
    assert.ok((motion.match(/scopeKind:\s*"token"/g) || []).length >= 2, "duration and curve rows need scopeKind token");
    assert.match(motion, /SettingRow\s*\{/);
    assert.match(motion, /SettingsSlider\s*\{/);
    assert.match(motion, /SettingTextField\s*\{/);
    assert.match(motion, /minimum:\s*0/);
    assert.match(motion, /maximum:\s*2000/);
    assert.match(motion, /step:\s*10/);
    assert.doesNotMatch(motion, /SettingsScope\.isGlobalOnly|scopeLocked/, "anim locking must come from SettingRow");

    // Curve edits format the stored array and only write parsed valid values.
    assert.match(motion, /Editors\.formatCurveText\(/);
    const parsedIndex = motion.indexOf("Editors.parseCurveText(");
    const guardIndex = motion.indexOf("if (parsed.valid)");
    const setIndex = motion.indexOf("SettingsScope.setToken(\"anim.curves.\"", guardIndex);
    assert.ok(parsedIndex >= 0, "missing parseCurveText call");
    assert.ok(guardIndex > parsedIndex, "curve parse must be guarded by parsed.valid");
    assert.ok(setIndex > guardIndex, "curve setToken must stay inside parsed.valid guard");
    assert.match(blockAfter(motion, "if (parsed.valid)"), /SettingsScope\.setToken\(/);
    assert.match(motion, /Invalid curve/i);
    assert.match(motion, /Colors\.error/);
    assert.match(motion, /onCurveTextChanged\s*:/);

    // Runtime scale/preset note and preview.
    assert.match(motion, /Animations/);
    assert.match(motion, /Motion scale|scale/i);
    assert.match(motion, /preset/i);
    assert.match(motion, /Appearance\.anim\.scale/);
    assert.match(motion, /Appearance\.anim\.curvePreset/);
    assert.match(motion, /CurvePreview\s*\{/);
});

test("settings search indexes tokens page terms and every entry points to a real page", () => {
    const pages = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);
    for (const query of ["tokens", "radii", "radius", "spacing", "typography", "motion", "font"]) {
        const results = search.find(query, pages);
        assert.ok(results.some(entry => entry.page === "tokens"), `search '${query}' has no tokens result`);
    }
    assert.ok(search.entries.some(entry => entry.page === "tokens"), "no tokens search entries");
    for (const entry of search.entries)
        assert.ok(pages.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});
