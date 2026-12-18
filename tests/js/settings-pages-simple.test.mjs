import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const BackgroundLayout = loadQmlLibrary(path.join(root, "quickshell/services/BackgroundLayout.js"), ["clockAnchor"]);

const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";
const defaultsRel = "quickshell/modules/settings/SettingsDefaults.js";
const backgroundRel = "quickshell/modules/settings/pages/BackgroundPage.qml";
const backgroundCardsRel = "quickshell/modules/settings/pages/background";
const sidebarRel = "quickshell/modules/settings/pages/SidebarPage.qml";
const osdRel = "quickshell/modules/settings/pages/OsdPage.qml";

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function backgroundFiles() {
    const files = [backgroundRel];
    const dir = path.join(root, backgroundCardsRel);
    if (fs.existsSync(dir)) {
        for (const name of fs.readdirSync(dir).sort()) {
            if (name.endsWith(".qml"))
                files.push(path.posix.join(backgroundCardsRel, name));
        }
    }
    return files;
}

function readBackgroundSource() {
    return backgroundFiles().map(read).join("\n");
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

function hasPath(obj, parts) {
    let current = obj;
    for (const part of parts) {
        if (current === null || typeof current !== "object" || !(part in current))
            return false;
        current = current[part];
    }
    return typeof current !== "undefined";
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

function assertSliderRange(row, scopePath, min, max, step) {
    assert.match(row, /SettingsSlider\s*\{/, `${scopePath}: missing SettingsSlider`);
    const slider = blockAfter(row, row.indexOf("SettingsSlider"));
    assert.match(slider, new RegExp(`minimum:\\s*${escapeRegex(String(min))}\\b`), `${scopePath}: minimum should be ${min}`);
    assert.match(slider, new RegExp(`maximum:\\s*${escapeRegex(String(max))}\\b`), `${scopePath}: maximum should be ${max}`);
    assert.match(slider, new RegExp(`step:\\s*${escapeRegex(String(step))}\\b`), `${scopePath}: step should be ${step}`);
}

const backgroundKeys = [
    "background.enabled",
    "background.wallpaperEnabled",
    "background.wallpaperTransition",
    "background.desktopClock.enabled",
    "background.desktopClock.scale",
    "background.desktopClock.position",
    "background.desktopClock.invertColors",
    "background.desktopClock.background.enabled",
    "background.desktopClock.background.opacity",
    "background.desktopClock.shadow.enabled",
    "background.desktopClock.shadow.opacity",
    "background.desktopClock.shadow.blur",
    "background.visualiser.enabled",
    "background.visualiser.autoHide",
    "background.visualiser.rounding",
    "background.visualiser.spacing",
    "background.visualiser.centerGap"
];

const sidebarKeys = [
    "sidebar.enabled",
    "sidebar.showOnHover",
    "sidebar.minHoverThreshold",
    "sidebar.dragThreshold",
    "paths.noNotifsPic"
];

const osdKeys = [
    "osd.enabled",
    "osd.hideDelay",
    "osd.enableBrightness",
    "osd.enableMicrophone",
    "osd.showOnHover"
];

const pages = {
    background: { rel: backgroundRel, keys: backgroundKeys },
    sidebar: { rel: sidebarRel, keys: sidebarKeys },
    osd: { rel: osdRel, keys: osdKeys }
};

test("catalog registers background, sidebar and osd with perScreen flags and expected order", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const ids = catalog.map(page => page.id);

    const background = catalog.find(page => page.id === "background");
    assert.ok(background, "catalog missing background page");
    assert.equal(background.perScreen, true);
    assert.equal(background.section, "Appearance");
    assert.equal(background.implemented, true);
    assert.notEqual(background.resettable, false);
    assert.ok(ids.indexOf("background") > ids.indexOf("wallpaper"), "background must come after wallpaper");
    assert.ok(ids.indexOf("background") < ids.indexOf("animations"), "background must stay in the Appearance group before animations");

    const sidebar = catalog.find(page => page.id === "sidebar");
    assert.ok(sidebar, "catalog missing sidebar page");
    assert.equal(sidebar.perScreen, true);
    assert.equal(sidebar.section, "Shell");
    assert.equal(sidebar.implemented, true);
    assert.notEqual(sidebar.resettable, false);
    assert.ok(ids.indexOf("sidebar") > ids.indexOf("drawers"), "sidebar must come after drawers");

    const osd = catalog.find(page => page.id === "osd");
    assert.ok(osd, "catalog missing osd page");
    assert.equal(osd.perScreen, true);
    assert.equal(osd.section, "Shell");
    assert.equal(osd.implemented, true);
    assert.notEqual(osd.resettable, false);
    assert.ok(ids.indexOf("osd") > ids.indexOf("sidebar"), "osd must come after sidebar or utilities");
    assert.ok(ids.indexOf("osd") < ids.indexOf("notifications"), "osd must stay in the Shell group before notifications");

    for (const page of [background, sidebar, osd]) {
        for (const field of ["title", "subtitle", "icon", "keywords"])
            assert.ok(typeof page[field] === "string" && page[field].length > 0, `${page.id}: ${field} must not be empty`);
    }
});

test("loader maps background, sidebar and osd pages", () => {
    const loader = read(loaderRel);
    const mapping = {
        background: "BackgroundPage",
        sidebar: "SidebarPage",
        osd: "OsdPage"
    };
    for (const [id, pageType] of Object.entries(mapping)) {
        const match = new RegExp(`case\\s+"${id}":\\s*return\\s+(\\w+)\\s*;`).exec(loader);
        assert.ok(match, `SettingsPageLoader missing ${id} case`);
        assert.match(
            loader,
            new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*${pageType}\\s*\\{\\s*\\}`),
            `${id} loader case must map to ${pageType}`
        );
    }
});

test("search indexes the new pages and controls and every entry points to a real page", () => {
    const catalog = loadLibrary(pagesRel).pages;
    const search = loadLibrary(searchRel);

    for (const id of ["background", "sidebar", "osd"])
        assert.ok(search.entries.some(entry => entry.page === id), `no search entries for ${id}`);

    const queries = {
        background: ["background", "clock", "visualiser", "shadow", "invert"],
        sidebar: ["sidebar", "hover", "drag", "noNotifsPic", "empty"],
        osd: ["osd", "brightness", "microphone", "hide", "on hover"]
    };
    for (const [id, terms] of Object.entries(queries)) {
        for (const query of terms) {
            const results = search.find(query, catalog);
            assert.ok(results.some(entry => entry.page === id), `search '${query}' has no ${id} result`);
        }
    }

    for (const entry of search.entries)
        assert.ok(catalog.some(page => page.id === entry.page), `search entry references unknown page ${entry.page}`);
});

test("new settings pages stay within 300 lines and bind cfg and scope rows", () => {
    for (const [id, { rel, keys }] of Object.entries(pages)) {
        assert.ok(fs.existsSync(path.join(root, rel)), `${rel} should exist`);
        const src = read(rel);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);

        for (const imp of ["QtQuick", "QtQuick\\.Layouts", "qs\\.components", "qs\\.config", "qs\\.services", "qs\\.modules\\.settings"])
            assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"), `${rel}: missing ${imp} import`);

        assert.match(src, /function\s+resetPage\s*\(/, `${rel}: missing resetPage()`);
        assert.match(src, /readonly\s+property\s+var\s+cfg\s*:\s*SettingsScope\.config\b/, `${rel}: missing cfg binding`);

        const scopeSrc = id === "background" ? readBackgroundSource() : src;
        if (id === "background") {
            for (const cardRel of backgroundFiles().slice(1)) {
                const cardSrc = read(cardRel);
                assert.ok(lineCount(cardSrc) <= 300, `${cardRel}: ${lineCount(cardSrc)} lines`);
            }
        }

        for (const key of keys) {
            assert.match(scopeSrc, new RegExp(`scopePath:\\s*"${escapeRegex(key)}"`), `${rel}: missing scopePath ${key}`);
            assert.match(scopeSrc, new RegExp(`\\bcfg\\.${escapeRegex(key)}\\b`), `${rel}: missing cfg.${key} usage`);
        }
    }
});

test("BackgroundPage covers background, clock and visualiser keys with exact ranges and position options", () => {
    const src = readBackgroundSource();

    const clockPositions = vm.runInNewContext("[" + bracketAfter(src, "property var clockPositions") + "]", {});
    assert.deepEqual(clockPositions.map(option => option.value), [
        "top-left", "top-center", "top-right",
        "middle-left", "middle-center", "middle-right",
        "bottom-left", "bottom-center", "bottom-right"
    ]);
    assert.deepEqual(clockPositions.map(option => option.label), [
        "Top left", "Top center", "Top right",
        "Middle left", "Middle center", "Middle right",
        "Bottom left", "Bottom center", "Bottom right"
    ]);

    // Every offered position must resolve to its intended clock anchor, not
    // the bottom-right fallback used for unknown position strings.
    const cutout = { x: 64, y: 12, right: 1908, bottom: 1068, width: 1844, height: 1056 };
    const fallback = BackgroundLayout.clockAnchor("not-a-position", cutout, 200, 100, 24);
    for (const option of clockPositions) {
        const parts = option.value.split("-");
        const vertical = parts[0];
        const horizontal = parts[1];
        assert.ok(["top", "middle", "bottom"].includes(vertical), `${option.value}: invalid vertical anchor`);
        assert.ok(["left", "center", "right"].includes(horizontal), `${option.value}: invalid horizontal anchor`);
        const expectedX = horizontal === "left"
            ? cutout.x + 24
            : horizontal === "center"
                ? cutout.x + (cutout.width - 200) / 2
                : cutout.right - 200 - 24;
        const expectedY = vertical === "top"
            ? cutout.y + 24
            : vertical === "middle"
                ? cutout.y + (cutout.height - 100) / 2
                : cutout.bottom - 100 - 24;
        const anchor = BackgroundLayout.clockAnchor(option.value, cutout, 200, 100, 24);
        assert.deepEqual(anchor, { x: expectedX, y: expectedY }, `${option.value}: unexpected clock anchor`);
        if (option.value !== "bottom-right")
            assert.notDeepEqual(anchor, fallback, `${option.value}: fell back to bottom-right`);
    }

    const positionRow = rowBlock(src, "background.desktopClock.position");
    assert.match(positionRow, /SettingDropdown\s*\{/);
    assert.match(positionRow, /options:\s*root\.clockPositions/);
    assert.match(positionRow, /current:\s*cfg\.background\.desktopClock\.position/);
    assert.match(positionRow, /onSelected:\s*\w+\s*=>\s*cfg\.background\.desktopClock\.position\s*=\s*\w+/);

    assertSliderRange(rowBlock(src, "background.desktopClock.scale"), "background.desktopClock.scale", 0.25, 3, 0.05);
    assertSliderRange(rowBlock(src, "background.desktopClock.background.opacity"), "background.desktopClock.background.opacity", 0, 1, 0.05);
    assertSliderRange(rowBlock(src, "background.desktopClock.shadow.opacity"), "background.desktopClock.shadow.opacity", 0, 1, 0.05);
    assertSliderRange(rowBlock(src, "background.desktopClock.shadow.blur"), "background.desktopClock.shadow.blur", 0, 2, 0.05);
    assertSliderRange(rowBlock(src, "background.visualiser.rounding"), "background.visualiser.rounding", 0, 3, 0.1);
    assertSliderRange(rowBlock(src, "background.visualiser.spacing"), "background.visualiser.spacing", 0, 4, 0.1);
    assertSliderRange(rowBlock(src, "background.visualiser.centerGap"), "background.visualiser.centerGap", 0, 0.8, 0.05);

    // Dead blur flags stay inactive but the page explains they are unsupported.
    assert.match(src, /blur/i);
    assert.match(src, /not supported|unsupported/i);
    for (const dead of ["background.desktopClock.background.blur", "background.visualiser.blur"]) {
        assert.doesNotMatch(src, new RegExp(`scopePath:\\s*"${escapeRegex(dead)}"`), `blur key must not be a scoped row: ${dead}`);
        assert.doesNotMatch(src, new RegExp(`\\bcfg\\.${escapeRegex(dead)}\\b`), `blur key must not be bound: ${dead}`);
    }
});

test("BackgroundPage scopes wallpaper rendering rows with the engine helper options", () => {
    const src = readBackgroundSource();
    for (const key of ["background.wallpaperEnabled", "background.wallpaperTransition"]) {
        assert.match(src, new RegExp(`scopePath:\\s*"${escapeRegex(key)}"`), `missing ${key} row`);
        assert.match(src, new RegExp(`\\bcfg\\.${escapeRegex(key)}\\b`), `missing cfg.${key} usage`);
    }
    assert.match(src, /WallpaperTransition\.options/);
    assert.match(src, /WallpaperTransition\.normalize\(\s*cfg\.background\.wallpaperTransition\s*\)/);
    assert.match(src, /import\s+["'][^"']*WallpaperTransition\.js["']\s+as\s+WallpaperTransition/);

    const rendering = read("quickshell/modules/settings/pages/background/BackgroundRenderingCard.qml");
    assert.match(rendering, /Settings\s*→\s*Wallpaper/, "missing pointer to Settings → Wallpaper");
    assert.match(rendering, /global rendering controls/i);
    assert.match(rendering, /both the background layer \(background\.enabled\) and In-shell wallpaper are enabled/);
    assert.match(rendering, /falls back to awww for still images and the legacy video window/);
});

test("SidebarPage covers sidebar keys and scoped empty-state image path", () => {
    const src = read(sidebarRel);
    const row = rowBlock(src, "paths.noNotifsPic");
    assert.match(row, /SettingTextField\s*\{/);
    assert.match(row, /text:\s*cfg\.paths\.noNotifsPic/);
    assert.match(src, /FilePicker\s*\{/);
    assert.match(src, /onAccepted:\s*path\s*=>\s*\{?\s*cfg\.paths\.noNotifsPic\s*=\s*path/);

    const hoverRow = rowBlock(src, "sidebar.minHoverThreshold");
    assertSliderRange(hoverRow, "sidebar.minHoverThreshold", 200, 1000, 10);
    assert.match(hoverRow, /hover strip/i, "minHoverThreshold should describe the edge hover strip height");
    assert.match(hoverRow, /screen edge/i);
    assertSliderRange(rowBlock(src, "sidebar.dragThreshold"), "sidebar.dragThreshold", 5, 300, 5);
});

test("OsdPage covers OSD keys with exact delay range and resets use global Config defaults", () => {
    const src = read(osdRel);
    assertSliderRange(rowBlock(src, "osd.hideDelay"), "osd.hideDelay", 100, 10000, 100);

    const defaults = loadLibrary(defaultsRel);
    for (const { rel, keys } of Object.values(pages)) {
        const pageSrc = read(rel);
        const resetBody = functionBody(pageSrc, "function resetPage(): void");
        assert.match(resetBody, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/, `${rel}: resetPage must skip monitor scope`);
        assert.doesNotMatch(resetBody, /\bcfg\./, `${rel}: resetPage must write global Config`);
        for (const key of keys) {
            const parts = key.split(".");
            assert.ok(hasPath(defaults, parts), `SettingsDefaults missing ${key}`);
            const assignment = new RegExp(`Config\\.${escapeRegex(key)}\\s*=\\s*Defaults\\.${escapeRegex(key)}\\s*;`);
            assert.match(resetBody, assignment, `${rel}: resetPage missing ${key}`);
        }
    }
});
