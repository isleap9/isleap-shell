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
const drawersRel = "quickshell/modules/settings/pages/DrawersPage.qml";
const animationsRel = "quickshell/modules/settings/pages/AnimationsPage.qml";
const appearanceRel = "quickshell/modules/settings/pages/AppearancePage.qml";

const drawerKeys = [
    "openOnHover",
    "hoverDelayMs",
    "launcherWidth",
    "controlCenterWidth"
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

function functionRange(src, header) {
    const start = src.indexOf(header);
    assert.ok(start >= 0, `missing ${header}`);
    const open = src.indexOf("{", start + header.length);
    assert.ok(open >= 0, `missing block after ${header}`);
    let depth = 0;
    for (let i = open; i < src.length; i++) {
        if (src[i] === "{") depth++;
        else if (src[i] === "}") {
            depth--;
            if (depth === 0)
                return [start, i + 1];
        }
    }
    assert.fail(`unclosed block after ${header}`);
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

function sliderBlock(row, key) {
    assert.match(row, /SettingsSlider\s*\{/, `${key}: missing SettingsSlider`);
    return blockAfter(row, row.indexOf("SettingsSlider"));
}

function assertSlider(slider, key, min, max, step, suffix, decimals = 0) {
    assert.match(slider, new RegExp(`minimum:\\s*${escapeRegex(String(min))}\\b`), `${key}: minimum should be ${min}`);
    assert.match(slider, new RegExp(`maximum:\\s*${escapeRegex(String(max))}\\b`), `${key}: maximum should be ${max}`);
    assert.match(slider, new RegExp(`step:\\s*${escapeRegex(String(step))}\\b`), `${key}: step should be ${step}`);
    assert.match(slider, new RegExp(`decimals:\\s*${decimals}\\b`), `${key}: decimals should be ${decimals}`);
    assert.match(slider, new RegExp(`suffix:\\s*"${escapeRegex(suffix)}"`), `${key}: suffix should be ${suffix}`);
}

function assertResolvableImports(rel, src) {
    const fileDir = path.dirname(path.join(root, rel));
    for (const match of src.matchAll(/^import\s+(?:([\w.]+)|"([^"]+)")(?:\s+as\s+\w+)?\s*$/gm)) {
        const moduleName = match[1];
        const relative = match[2];
        if (moduleName) {
            if (!moduleName.startsWith("qs."))
                continue;
            const target = path.join(root, "quickshell", moduleName.slice(3).split(".").join("/"));
            assert.ok(
                fs.existsSync(target) || fs.existsSync(`${target}.qml`),
                `${rel}: unresolved import ${moduleName}`
            );
        } else if (relative) {
            const target = path.resolve(fileDir, relative);
            assert.ok(
                fs.existsSync(target) || fs.existsSync(`${target}.qml`),
                `${rel}: unresolved relative import ${relative}`
            );
        }
    }
}

test("catalog marks drawers per-screen and keeps appearance and animations global-only", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const byId = Object.fromEntries(catalog.map(page => [page.id, page]));
    const drawers = byId.drawers;
    const appearance = byId.appearance;
    const animations = byId.animations;

    assert.ok(drawers, "catalog missing drawers page");
    assert.equal(drawers.perScreen, true, "drawers must be per-screen");
    assert.equal(drawers.section, "Shell");
    assert.equal(drawers.implemented, true);
    assert.notEqual(drawers.resettable, false);
    for (const field of ["title", "subtitle", "icon", "keywords"])
        assert.ok(typeof drawers[field] === "string" && drawers[field].length > 0, `drawers: ${field} must not be empty`);

    assert.ok(appearance, "catalog missing appearance page");
    assert.equal(appearance.perScreen, false, "appearance must stay global-only");
    assert.ok(animations, "catalog missing animations page");
    assert.equal(animations.perScreen, false, "animations must stay global-only");

    const loader = read(loaderRel);
    for (const [id, component] of [
        ["appearance", "AppearancePage"],
        ["drawers", "DrawersPage"],
        ["animations", "AnimationsPage"]
    ]) {
        const match = new RegExp(`case\\s+"${id}":\\s*return\\s+(\\w+)\\s*;`).exec(loader);
        assert.ok(match, `SettingsPageLoader missing ${id} case`);
        assert.match(
            loader,
            new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*${component}\\s*\\{\\s*\\}`),
            `${id} loader case must map to ${component}`
        );
    }
});

test("DrawersPage binds all four rows through scoped cfg with preserved slider ranges", () => {
    assert.ok(fs.existsSync(path.join(root, drawersRel)), `${drawersRel} should exist`);
    const src = read(drawersRel);
    assert.ok(lineCount(src) <= 300, `${drawersRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${drawersRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assertResolvableImports(drawersRel, src);

    assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/);

    let scopePathCount = 0;
    for (const key of drawerKeys) {
        const scopePath = `drawers.${key}`;
        const matches = (src.match(new RegExp(`scopePath:\\s*"${escapeRegex(scopePath)}"`, "g")) || []).length;
        assert.equal(matches, 1, `${scopePath}: expected exactly one scopePath, found ${matches}`);
        scopePathCount++;
    }
    assert.equal((src.match(/scopePath:\s*"/g) || []).length, scopePathCount, "DrawersPage should carry only the four drawer scope paths");

    const openRow = rowBlock(src, "drawers.openOnHover");
    findComponentBlock(openRow, "M3Switch", /checked:\s*cfg\.drawers\.openOnHover\b/, "openOnHover switch");
    assert.match(openRow, /onToggled:\s*checked\s*=>\s*cfg\.drawers\.openOnHover\s*=\s*checked/);
    assert.doesNotMatch(openRow, /Config\./);

    const delayRow = rowBlock(src, "drawers.hoverDelayMs");
    assert.match(delayRow, /enabled:\s*cfg\.drawers\.openOnHover\b/, "hover delay row must enable from scoped openOnHover");
    const delaySlider = sliderBlock(delayRow, "drawers.hoverDelayMs");
    assertSlider(delaySlider, "drawers.hoverDelayMs", 0, 600, 25, " ms");
    assert.match(delaySlider, /value:\s*cfg\.drawers\.hoverDelayMs\b/);
    assert.match(delayRow, /onMoved:\s*value\s*=>\s*cfg\.drawers\.hoverDelayMs\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(delayRow, /Config\./);

    const launcherRow = rowBlock(src, "drawers.launcherWidth");
    const launcherSlider = sliderBlock(launcherRow, "drawers.launcherWidth");
    assertSlider(launcherSlider, "drawers.launcherWidth", 520, 1000, 10, " px");
    assert.match(launcherSlider, /value:\s*cfg\.drawers\.launcherWidth\b/);
    assert.match(launcherRow, /onMoved:\s*value\s*=>\s*cfg\.drawers\.launcherWidth\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(launcherRow, /Config\./);

    const centerRow = rowBlock(src, "drawers.controlCenterWidth");
    const centerSlider = sliderBlock(centerRow, "drawers.controlCenterWidth");
    assertSlider(centerSlider, "drawers.controlCenterWidth", 320, 560, 8, " px");
    assert.match(centerSlider, /value:\s*cfg\.drawers\.controlCenterWidth\b/);
    assert.match(centerRow, /onMoved:\s*value\s*=>\s*cfg\.drawers\.controlCenterWidth\s*=\s*Math\.round\(value\)/);
    assert.doesNotMatch(centerRow, /Config\./);

    const [resetStart, resetEnd] = functionRange(src, "function resetPage(): void");
    const outsideReset = src.slice(0, resetStart) + src.slice(resetEnd);
    assert.doesNotMatch(outsideReset, /\bConfig\./, "DrawersPage must not reference global Config outside resetPage");
    assert.doesNotMatch(outsideReset, /SettingsScope\.isScreen/);
});

test("DrawersPage resetPage is Global-only and restores all drawer defaults in one synchronous batch", () => {
    const src = read(drawersRel);
    const resetBody = functionBody(src, "function resetPage(): void");

    assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.doesNotMatch(resetBody, /\bcfg\./, "resetPage must write global Config");
    assert.doesNotMatch(resetBody, /\bTimer\b|Qt\.callLater|setTimeout/, "resetPage must complete synchronously");
    assert.doesNotMatch(src, /\bTimer\s*\{/, "DrawersPage must not own a reset Timer");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/, "resetPage must apply one synchronous Config batch");
    assert.equal((resetBody.match(/Config\.batchUpdate\(/g) || []).length, 1, "resetPage must use exactly one batchUpdate");
    assert.match(resetBody, /const\s+defaults\s*=\s*JSON\.parse\(\s*JSON\.stringify\(\s*Defaults\.drawers\s*\)\s*\)/, "resetPage must deep-clone drawer defaults");

    for (const key of drawerKeys) {
        assert.match(
            resetBody,
            new RegExp(`Config\\.drawers\\.${key}\\s*=\\s*defaults\\.${key}\\s*;`),
            `resetPage missing drawers.${key}`
        );
    }
    const assignments = resetBody.match(/Config\.drawers\.\w+\s*=/g) || [];
    assert.equal(assignments.length, drawerKeys.length, "resetPage should reset exactly the four drawer keys");
    assert.doesNotMatch(resetBody, /Config\.(?:appearance|bar|launcher|notifications|services|osd)\b/);

    const defaults = loadLibrary(defaultsRel).drawers;
    assert.deepEqual(defaults, {
        openOnHover: true,
        hoverDelayMs: 150,
        launcherWidth: 720,
        controlCenterWidth: 408
    });

    const screenConfig = loadLibrary(screenConfigRel);
    for (const key of drawerKeys) {
        const scopePath = `drawers.${key}`;
        assert.equal(screenConfig.isGlobalOnly(scopePath), false, `${scopePath} must be per-monitor`);
        assert.equal(screenConfig.isObjectPath(scopePath), false, `${scopePath} must be a leaf path`);
    }
});

test("AnimationsPage documents raw Motion tokens as global-only while preserving controls and reset", () => {
    assert.ok(fs.existsSync(path.join(root, animationsRel)), `${animationsRel} should exist`);
    const src = read(animationsRel);
    assert.ok(lineCount(src) <= 300, `${animationsRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${animationsRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assertResolvableImports(animationsRel, src);
    assert.match(src, /readonly\s+property\s+var\s+screenTokens\s*:\s*Appearance\.forScreen\(QsWindow\.window/);

    const note = findComponentBlock(src, "Card", /Tokens\s*(?:→|->)\s*Motion/, "Motion tokens note");
    assert.match(note, /raw/i);
    assert.match(note, /duration/i);
    assert.match(note, /curve/i);
    assert.match(note, /Tokens\s*(?:→|->)\s*Motion/);
    assert.match(note, /global-only|global only/i);
    assert.match(note, /not per-monitor|per-monitor|monitor scope/i);
    assert.match(note, /Motion scale/i);
    assert.match(note, /curve preset/i);
    assert.match(note, /apply|transform/i);
    assert.doesNotMatch(note, /\bConfig\./, "note card must not add controls");

    const scaleRow = findComponentBlock(src, "SettingRow", /label:\s*"Animation scale"/, "animation scale row");
    const scaleSlider = sliderBlock(scaleRow, "appearance.animScale");
    assertSlider(scaleSlider, "appearance.animScale", 0, 2, 0.05, "×", 2);
    assert.match(scaleSlider, /value:\s*Config\.appearance\.animScale\b/);
    assert.match(scaleRow, /onMoved:\s*value\s*=>\s*Config\.appearance\.animScale\s*=\s*value/);

    for (const preset of ["material", "smooth", "snappy", "linear"])
        assert.match(src, new RegExp(`value:\\s*"${preset}"`), `AnimationsPage missing curve preset ${preset}`);
    const presetChip = findComponentBlock(src, "Chip", /selected:\s*Config\.appearance\.curvePreset\b/, "curve preset chip");
    assert.match(presetChip, /onClicked:\s*Config\.appearance\.curvePreset\s*=\s*modelData\.value/);
    findComponentBlock(src, "CurvePreview", /Layout\.fillWidth:\s*true/, "motion preview");

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/);
    assert.match(resetBody, /Config\.appearance\.animScale\s*=\s*Defaults\.appearance\.animScale\s*;/);
    assert.match(resetBody, /Config\.appearance\.curvePreset\s*=\s*Defaults\.appearance\.curvePreset\s*;/);
    assert.equal((resetBody.match(/Config\.appearance\.\w+\s*=/g) || []).length, 2, "AnimationsPage reset should keep restoring only the two animation settings");
    assert.match(src, /CurvePreview\s*\{/);
});

test("AppearancePage notes unsupported transparency and custom seed without changing controls or reset", () => {
    assert.ok(fs.existsSync(path.join(root, appearanceRel)), `${appearanceRel} should exist`);
    const src = read(appearanceRel);
    assert.ok(lineCount(src) <= 300, `${appearanceRel}: ${lineCount(src)} lines`);

    for (const imp of ["QtQuick", "Quickshell", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${appearanceRel}: missing ${imp} import`);
    assert.match(src, /import\s+["'][^"']*SettingsDefaults\.js["']\s+as\s+Defaults/);
    assertResolvableImports(appearanceRel, src);
    assert.match(src, /readonly\s+property\s+var\s+screenTokens\s*:\s*Appearance\.forScreen\(QsWindow\.window/);

    const note = findComponentBlock(src, "Card", /transparency[\s\S]*custom\s*seed|custom\s*seed[\s\S]*transparency/i, "unsupported appearance note");
    assert.match(note, /appearance\.transparency/);
    assert.match(note, /appearance\.customSeed/);
    assert.match(note, /not\s+(?:implemented|wired|exposed)|unsupported/i);
    assert.match(note, /not\s+exposed|not\s+wired/i);
    assert.match(note, /font\.family:\s*(?:root\.)?screenTokens\.fonts\.ui/);
    assert.match(note, /color:\s*Colors\./);
    assert.doesNotMatch(note, /\bConfig\./, "unsupported note must not add controls");
    assert.doesNotMatch(src, /Config\.appearance\.(?:transparency|customSeed)\b/, "unsupported appearance keys must not be active controls");

    findComponentBlock(src, "FilePicker", /title:\s*"Choose a user icon"/, "user icon picker");
    for (const title of ["User icon", "Palette preview", "Per-app theming"])
        assert.match(src, new RegExp(`title:\\s*"${escapeRegex(title)}"`), `AppearancePage missing card ${title}`);
    assert.match(src, /\bSchemeCard\s*\{/);

    const applyKeys = ["quickshell", "hyprland", "kitty", "starship", "gtkqt", "btop"];
    for (const key of applyKeys) {
        const row = findComponentBlock(
            src,
            "SettingRow",
            new RegExp(`checked:\\s*Config\\.theming\\.apply\\.${key}\\b`),
            `theming apply ${key}`
        );
        assert.match(row, new RegExp(`onToggled:\\s*checked\\s*=>\\s*Config\\.theming\\.apply\\.${key}\\s*=\\s*checked`));
    }

    const resetBody = functionBody(src, "function resetPage(): void");
    assert.match(resetBody, /Config\.batchUpdate\(\s*\(\s*\)\s*=>\s*\{/);
    for (const [key, defaultPath] of [
        ["appearance.mode", "appearance.mode"],
        ["appearance.schemeType", "appearance.schemeType"],
        ["appearance.schemeName", "appearance.schemeName"],
        ["appearance.schemeFlavour", "appearance.schemeFlavour"],
        ["appearance.contrast", "appearance.contrast"],
        ["appearance.avatar", "appearance.avatar"],
        ["theming.apply.quickshell", "themingApply.quickshell"],
        ["theming.apply.hyprland", "themingApply.hyprland"],
        ["theming.apply.kitty", "themingApply.kitty"],
        ["theming.apply.starship", "themingApply.starship"],
        ["theming.apply.gtkqt", "themingApply.gtkqt"],
        ["theming.apply.btop", "themingApply.btop"]
    ]) {
        const pattern = `Config.${key} = Defaults.${defaultPath};`;
        assert.ok(resetBody.includes(pattern), `AppearancePage reset missing ${pattern}`);
    }
    assert.doesNotMatch(resetBody, /\bSettingsScope\b|\bTimer\b|transparency|customSeed/);
});

test("search index covers the new scope and notes, references valid pages and production files stay within 300 lines", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);

    for (const entry of search.entries) {
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
        assert.ok(typeof entry.title === "string" && entry.title.length > 0, "search entry missing title");
        assert.ok(typeof entry.description === "string" && entry.description.length > 0, "search entry missing description");
        assert.ok(typeof entry.keywords === "string" && entry.keywords.length > 0, "search entry missing keywords");
    }

    const drawersEntries = search.entries.filter(entry => entry.page === "drawers");
    assert.ok(drawersEntries.length >= 4, "expected existing drawer control entries");
    assert.ok(
        drawersEntries.some(entry => /per monitor|per-monitor/i.test(entry.title + " " + entry.description + " " + entry.keywords)),
        "drawer search entries should mention per-monitor scope"
    );
    assert.ok(search.find("drawer scope", catalog).some(entry => entry.page === "drawers"));

    assert.ok(
        search.entries.some(entry => entry.page === "animations" && /raw/i.test(entry.title + " " + entry.description) && /tokens|duration|curve/i.test(entry.title + " " + entry.description + " " + entry.keywords) && /global-only|global only|global/i.test(entry.keywords)),
        "animations search entries should cover raw Motion tokens and global-only scope"
    );
    assert.ok(search.find("raw motion tokens", catalog).some(entry => entry.page === "animations"));

    assert.ok(
        search.entries.some(entry => entry.page === "appearance" && /transparency/i.test(entry.title + " " + entry.description + " " + entry.keywords) && /custom\s*seed|customSeed/i.test(entry.title + " " + entry.description + " " + entry.keywords)),
        "appearance search entries should cover unsupported transparency and custom seed"
    );
    assert.ok(search.find("transparency custom seed", catalog).some(entry => entry.page === "appearance"));

    for (const rel of [pagesRel, searchRel, drawersRel, animationsRel, appearanceRel]) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const lines = lineCount(read(rel));
        assert.ok(lines <= 300, `${rel}: ${lines} lines`);
    }
});
