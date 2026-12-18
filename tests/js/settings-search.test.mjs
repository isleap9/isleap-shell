import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const pagesRel = "quickshell/modules/settings/SettingsPages.js";
const searchRel = "quickshell/modules/settings/SettingsSearch.js";

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function loadLibrary(rel) {
    const source = read(rel);
    assert.doesNotMatch(source, /^\s*\.import\b/m, `${rel}: must stay plain JS loadable from Node vm`);
    const stripped = source.replace(/^\s*\.pragma\s+library\s*$/m, "");
    const context = {};
    vm.createContext(context);
    vm.runInContext(stripped, context, { filename: rel });
    return context;
}

const catalog = loadLibrary(pagesRel).pages;
const search = loadLibrary(searchRel);
const pageIds = new Set(catalog.map(page => page.id));

test("every catalog page has search entries and every entry points to a real page", () => {
    assert.ok(Array.isArray(catalog) && catalog.length > 0, "settings catalog must not be empty");
    assert.ok(Array.isArray(search.entries) && search.entries.length > 0, "search entries must not be empty");
    assert.equal(typeof search.find, "function", "SettingsSearch.js must export find(query, pages)");

    for (const page of catalog) {
        assert.ok(
            search.entries.some(entry => entry.page === page.id),
            `catalog page ${page.id} has no search entries`
        );
    }

    for (const entry of search.entries) {
        assert.ok(pageIds.has(entry.page), `search entry references unknown page ${entry.page}`);
        for (const field of ["title", "description", "keywords"]) {
            assert.equal(typeof entry[field], "string", `${entry.page} / ${entry.title}: ${field} must be a string`);
            assert.ok(entry[field].trim().length > 0, `${entry.page} / ${entry.title}: ${field} must not be empty`);
        }
    }
});

test("find returns the expected result shape with catalog page titles", () => {
    const results = search.find("tokens", catalog);
    assert.ok(results.length > 0, "find('tokens') returned no results");
    for (const result of results) {
        assert.deepEqual(Object.keys(result).sort(), ["description", "page", "pageTitle", "title"]);
        assert.ok(pageIds.has(result.page), `result references unknown page ${result.page}`);
        const expected = catalog.find(page => page.id === result.page);
        assert.equal(result.pageTitle, expected.title, "pageTitle must match the catalog title");
        for (const field of ["title", "description"])
            assert.ok(typeof result[field] === "string" && result[field].trim().length > 0, `${field} must not be empty`);
    }
    assert.ok(results.some(result => result.page === "tokens"), "find('tokens') should resolve to the Tokens page");
});

test("find is case-insensitive, trims whitespace and requires every term", () => {
    const baseline = search.find("tokens", catalog);
    assert.deepEqual(search.find("  tokens  ", catalog), baseline);
    assert.deepEqual(search.find("\ttokens\n", catalog), baseline);
    assert.deepEqual(search.find("TOKENS", catalog), baseline);
    assert.deepEqual(search.find("  bar   radius  ", catalog), search.find("bar radius", catalog));

    assert.deepEqual(search.find("", catalog), []);
    assert.deepEqual(search.find("   ", catalog), []);
    assert.deepEqual(search.find(null, catalog), []);
    assert.deepEqual(search.find(undefined, catalog), []);

    const multi = search.find("bar radius", catalog);
    assert.ok(multi.length > 0, "find('bar radius') should match bar radius entries");
    for (const result of multi) {
        const entry = search.entries.find(item => item.page === result.page && item.title === result.title);
        const haystack = `${entry.title} ${entry.description} ${entry.keywords} ${result.pageTitle}`.toLowerCase();
        assert.ok(haystack.includes("bar") && haystack.includes("radius"), "multi-term search must match all terms");
    }
    assert.deepEqual(search.find("bar radius notarealterm", catalog), []);
});

test("new page and control queries resolve to their expected pages", () => {
    const queries = [
        ["tokens", ["tokens"]],
        ["radius", ["tokens"]],
        ["fonts", ["tokens"]],
        ["motion curve", ["tokens"]],
        ["monitor scope", ["tokens", "bar"]],
        ["override", ["tokens", "bar", "drawers"]],
        ["reset monitor", ["tokens", "bar"]],
        ["background clock", ["background"]],
        ["visualiser", ["background"]],
        ["sidebar empty state", ["sidebar"]],
        ["quick toggles", ["utilities"]],
        ["VPN", ["utilities"]],
        ["game mode", ["utilities"]],
        ["OSD", ["osd"]],
        ["power menu", ["session"]],
        ["session GIF", ["session"]],
        ["apps terminal", ["apps"]],
        ["logo", ["apps"]],
        ["power idle", ["power"]],
        ["power battery", ["power"]],
        ["language units", ["language"]],
        ["notifications policy", ["notifications"]],
        ["launcher actions", ["launcher"]],
        ["fuzzy", ["launcher"]],
        ["dashboard media GIF", ["dashboard"]],
        ["weather override", ["dashboard"]],
        ["bar popouts", ["bar"]],
        ["workspace display type", ["bar"]],
        ["tray icon substitutions", ["bar"]],
        ["lyrics", ["services"]],
        ["player aliases", ["services"]],
        ["audio increment", ["services"]],
        ["polling", ["services"]],
        ["drawers per-monitor", ["drawers"]]
    ];

    for (const [query, expectedPages] of queries) {
        const results = search.find(query, catalog);
        const found = new Set(results.map(result => result.page));
        for (const expected of expectedPages) {
            assert.ok(found.has(expected), `search '${query}' did not resolve to ${expected} (got ${[...found].join(", ")})`);
        }
        for (const page of found)
            assert.ok(pageIds.has(page), `search '${query}' returned unknown page ${page}`);
    }
});
