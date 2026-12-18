import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const headerRel = "quickshell/modules/settings/SettingsHeader.qml";
const windowRel = "quickshell/modules/settings/SettingsWindow.qml";
const contentRel = "quickshell/modules/settings/SettingsContent.qml";
const loaderRel = "quickshell/modules/settings/SettingsPageLoader.qml";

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

function loadPages() {
    const source = read(pagesRel).replace(/^\s*\.pragma\s+library\s*$/m, "");
    const context = {};
    vm.createContext(context);
    vm.runInContext(source, context, { filename: pagesRel });
    assert.ok(Array.isArray(context.pages), "SettingsPages.js must define a pages array");
    return context.pages;
}

test("catalog keeps the existing page ids plus new pages with perScreen flags and section grouping", () => {
    const pages = loadPages();
    const ids = pages.map(page => page.id);

    assert.deepEqual(ids, [
        "appearance", "wallpaper", "background", "animations", "tokens",
        "bar", "monitors", "drawers", "sidebar", "utilities", "osd", "notifications", "session",
        "launcher", "dashboard", "files", "apps",
        "power", "language", "services", "keybinds", "cli", "about"
    ]);
    assert.equal(new Set(ids).size, ids.length, "catalog has duplicate page ids");

    for (const page of pages) {
        assert.equal(typeof page.perScreen, "boolean", `${page.id}: perScreen must be a boolean`);
        for (const field of ["id", "section", "title", "subtitle", "icon", "keywords"]) {
            assert.equal(typeof page[field], "string", `${page.id}: ${field} must be a string`);
            assert.ok(page[field].length > 0, `${page.id}: ${field} must not be empty`);
        }
        assert.equal(page.implemented, true, `${page.id}: implemented must stay true`);
        if (page.id === "about")
            assert.equal(page.resettable, false, "about keeps resettable: false");
        else
            assert.notEqual(page.resettable, false, `${page.id}: resettable must not be false`);
    }

    const scoped = pages.filter(page => page.perScreen).map(page => page.id).sort();
    assert.deepEqual(scoped, ["background", "bar", "dashboard", "drawers", "launcher", "notifications", "osd", "session", "sidebar", "tokens", "utilities"]);

    const sections = [...new Set(pages.map(page => page.section))];
    assert.deepEqual(sections, ["Appearance", "Shell", "Features", "System"]);
    const bySection = {};
    for (const section of sections)
        bySection[section] = pages.filter(page => page.section === section).map(page => page.id);
    assert.deepEqual(bySection, {
        Appearance: ["appearance", "wallpaper", "background", "animations", "tokens"],
        Shell: ["bar", "monitors", "drawers", "sidebar", "utilities", "osd", "notifications", "session"],
        Features: ["launcher", "dashboard", "files", "apps"],
        System: ["power", "language", "services", "keybinds", "cli", "about"]
    });
});

test("SettingsHeader embeds ScopeSelector, hides Reset page in monitor scope and emits reset monitor", () => {
    const src = read(headerRel);

    assert.match(src, /^import qs\.components\s*$/m);
    assert.match(src, /^import qs\.config\s*$/m);
    assert.match(src, /^import qs\.services\s*$/m);

    assert.match(src, /property\s+bool\s+showScopeSelector\s*:\s*false/);
    assert.match(src, /property\s+bool\s+scopeShowReset\b/);
    assert.match(src, /signal\s+resetMonitorRequested\b/);

    assert.match(src, /ScopeSelector\s*\{[\s\S]*?visible:\s*root\.showScopeSelector/);
    assert.match(src, /SettingsScope\.isScreen/);

    // Reset page only in Global scope; hidden while a monitor is selected.
    assert.match(src, /visible:\s*root\.canReset\s*&&\s*!SettingsScope\.isScreen/);
    assert.match(src, /text:\s*"Reset page"/);
    assert.match(src, /onClicked:\s*root\.resetRequested\(\)/);

    // Reset monitor action only for scoped pages in monitor scope.
    assert.match(src, /visible:\s*root\.showScopeSelector\s*&&\s*root\.scopeShowReset\s*&&\s*SettingsScope\.isScreen/);
    assert.match(src, /text:\s*"Reset monitor"/);
    assert.match(src, /onClicked:\s*root\.resetMonitorRequested\(\)/);

    // Existing title/subtitle/close header content stays intact.
    assert.match(src, /text:\s*root\.title/);
    assert.match(src, /text:\s*root\.subtitle/);
    assert.match(src, /icon:\s*"close"/);
    assert.match(src, /root\.closeRequested\(\)/);
    assert.ok(lineCount(src) <= 300, `${headerRel}: ${lineCount(src)} lines`);
});

test("SettingsContent hosts header, banner, flickable loader and scrollbar with scope guards", () => {
    const src = read(contentRel);

    for (const imp of ["QtQuick", "qs\\.components", "qs\\.services"])
        assert.match(src, new RegExp(`^import ${imp}\\s*$`, "m"));

    assert.match(src, /SettingsHeader\s*\{/);
    assert.match(src, /ScopeErrorBanner\s*\{/);
    assert.match(src, /Flickable\s*\{\s*\n\s*id:\s*pageFlick/);
    assert.match(src, /SettingsPageLoader\s*\{/);
    assert.match(src, /ScrollBar\s*\{/);

    assert.match(src, /property\s+var\s+currentPage\b/);
    assert.match(src, /property\s+string\s+pageShown\b/);
    assert.match(src, /signal\s+closeRequested\b/);

    // Headers/page loader bindings.
    assert.match(src, /showScopeSelector:\s*root\.pagePerScreen/);
    assert.match(src, /scopeShowReset:\s*root\.pagePerScreen/);
    assert.match(src, /pageShown:\s*root\.pageShown/);
    assert.match(src, /currentPage:\s*root\.currentPage/);
    assert.match(src, /onCloseRequested:\s*root\.closeRequested\(\)/);

    // Scope reset is applied once through the header action.
    const resetMonitorHandler = blockAfter(src, "onResetMonitorRequested:");
    assert.match(resetMonitorHandler, /SettingsScope\.resetMonitor\(\)/);

    // Page reset runs only in Global scope.
    const resetHandler = blockAfter(src, "onResetRequested:");
    assert.match(resetHandler, /if\s*\(\s*SettingsScope\.isScreen\s*\)\s*return;/);
    assert.match(resetHandler, /resetPage\(\)/);

    // Page content is disabled while the selected monitor's overlays are malformed.
    assert.match(src, /enabled:\s*!\(\s*SettingsScope\.readOnly\s*&&\s*root\.pagePerScreen\s*\)/);

    // Error banner only appears on per-screen pages with an overlay error.
    assert.match(src, /ScopeErrorBanner\s*\{[\s\S]*?visible:\s*root\.pagePerScreen\s*&&\s*SettingsScope\.isScreen\s*&&\s*SettingsScope\.error\.length\s*>\s*0/);

    // Page switch animation and scroll reset stay wired.
    assert.match(src, /SequentialAnimation\s*\{\s*\n\s*id:\s*pageSwitchAnim/);
    assert.match(src, /function\s+onPageChanged\(\)/);
    assert.match(src, /pageFlick\.contentY\s*=\s*0/);
    assert.match(src, /pageSwitchAnim\.restart\(\)/);
    assert.match(src, /root\.pageShown\s*=\s*Settings\.page/);
    assert.match(src, /root\.lastPageIndex\s*=\s*nextIndex/);
    assert.ok(lineCount(src) <= 300, `${contentRel}: ${lineCount(src)} lines`);
});

test("SettingsPageLoader maps all existing page ids plus new pages and falls back to PlaceholderPage", () => {
    const src = read(loaderRel);

    assert.match(src, /^import QtQuick\s*$/m);
    assert.match(src, /^import qs\.modules\.settings\.pages\s*$/m);
    assert.match(src, /^Loader\s*\{/m);
    assert.match(src, /property\s+string\s+pageShown\b/);
    assert.match(src, /property\s+var\s+currentPage\b/);

    const mapping = {
        appearance: "AppearancePage",
        bar: "BarPage",
        monitors: "MonitorsPage",
        drawers: "DrawersPage",
        dashboard: "DashboardPage",
        launcher: "LauncherPage",
        files: "FileManagerPage",
        notifications: "NotificationsPage",
        wallpaper: "WallpaperPage",
        background: "BackgroundPage",
        animations: "AnimationsPage",
        tokens: "TokensPage",
        sidebar: "SidebarPage",
        utilities: "UtilitiesPage",
        osd: "OsdPage",
        session: "SessionPage",
        apps: "AppsPage",
        power: "PowerPage",
        language: "LanguageRegionPage",
        keybinds: "KeybindsPage",
        cli: "CliPage",
        services: "ServicesPage",
        about: "AboutPage"
    };

    for (const [id, pageType] of Object.entries(mapping)) {
        const match = new RegExp(`case\\s+"${id}":\\s*return\\s+(\\w+)\\s*;`).exec(src);
        assert.ok(match, `missing loader case for ${id}`);
        assert.match(
            src,
            new RegExp(`Component\\s*\\{\\s*id:\\s*${match[1]}\\s*;\\s*${pageType}\\s*\\{\\s*\\}`),
            `${id} must map to ${pageType}`
        );
    }

    assert.match(src, /default:\s*return\s+placeholderComp\s*;/);
    assert.match(src, /Component\s*\{\s*id:\s*placeholderComp\s*;?\s*PlaceholderPage\s*\{/);
    assert.match(src, /PlaceholderPage\s*\{[\s\S]*?pageTitle:\s*root\.currentPage/);
    assert.match(src, /PlaceholderPage\s*\{[\s\S]*?pageIcon:\s*root\.currentPage/);
    assert.ok(lineCount(src) <= 300, `${loaderRel}: ${lineCount(src)} lines`);
});

test("SettingsWindow keeps navigation/search state and hosts SettingsContent", () => {
    const src = read(windowRel);

    assert.match(src, /^FloatingWindow\s*\{/m);
    assert.match(src, /SettingsNav\s*\{/);
    assert.match(src, /nav\.query/);
    assert.match(src, /nav\.clearQuery\(\)/);
    assert.match(src, /onPageSelected:/);
    assert.match(src, /onResultSelected:/);
    assert.match(src, /SettingsContent\s*\{/);
    assert.match(src, /currentPage:\s*win\.currentPage/);
    assert.match(src, /onCloseRequested:\s*Settings\.hide\(\)/);
    assert.match(src, /onFocusRequested:\s*rootItem\.forceActiveFocus\(\)/);
    assert.match(src, /readonly\s+property\s+var\s+currentPage/);

    // The right-panel page loader and animation moved to SettingsContent.
    assert.doesNotMatch(src, /SequentialAnimation/);
    assert.doesNotMatch(src, /Component\s*\{/);
    assert.ok(lineCount(src) <= 300, `${windowRel}: ${lineCount(src)} lines`);
});
