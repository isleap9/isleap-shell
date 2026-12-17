import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const S = loadQmlLibrary(path.join(dir, "LauncherSearch.js"), [
    "actionPrefix", "specialPrefix", "parseQuery", "regexify", "matchesRegexList",
    "scoreText", "scoreFields", "compareApps", "terminalCommand", "shellQuote",
    "parseFrequencies", "formatFrequencies"
]);

const cfg = { launcher: { prefixes: { actions: ">", calc: "=", emoji: ":" }, specialPrefix: "@" } };

test("action prefixes and subcommands", () => {
    assert.equal(S.actionPrefix(cfg), ">");
    assert.equal(S.specialPrefix(cfg), "@");
    assert.equal(S.actionPrefix({ launcher: { prefixes: { actions: "" } } }), "");
    assert.deepEqual(S.parseQuery(">", cfg), { mode: "actions", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">files", cfg), { mode: "actions", query: "files", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">calc 2+2", cfg), { mode: "calc", query: "2+2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">calc", cfg), { mode: "actions", query: "calc", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">wallpaper ", cfg), { mode: "wallpaper", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">wallpaper cat", cfg), { mode: "wallpaper", query: "cat", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">scheme nord", cfg), { mode: "scheme", query: "nord", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">variant dark", cfg), { mode: "variant", query: "dark", field: "", terminalOnly: false });
});

test("special app prefixes and legacy modes", () => {
    assert.deepEqual(S.parseQuery("@i fire", cfg), { mode: "apps", query: "fire", field: "id", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@c network", cfg), { mode: "apps", query: "network", field: "categories", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@d browser", cfg), { mode: "apps", query: "browser", field: "comment", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@e foot", cfg), { mode: "apps", query: "foot", field: "exec", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@w kitty", cfg), { mode: "apps", query: "kitty", field: "startupClass", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@g browser", cfg), { mode: "apps", query: "browser", field: "genericName", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@k term", cfg), { mode: "apps", query: "term", field: "keywords", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@t term", cfg), { mode: "apps", query: "term", field: "", terminalOnly: true });
    assert.deepEqual(S.parseQuery("@x foo", cfg), { mode: "auto", query: "@x foo", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("=2+2", cfg), { mode: "calc", query: "2+2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(":smile", cfg), { mode: "emoji", query: "smile", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(":w cat", cfg), { mode: "wallpaper", query: "cat", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(":w", cfg), { mode: "wallpaper", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("wall cat", cfg), { mode: "wallpaper", query: "cat", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("wall", cfg), { mode: "wallpaper", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("wallpaper", cfg), { mode: "auto", query: "wallpaper", field: "", terminalOnly: false });
    const off = { launcher: { prefixes: { actions: "", calc: "", emoji: "" }, specialPrefix: "" } };
    assert.deepEqual(S.parseQuery(">calc 2", off), { mode: "auto", query: ">calc 2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("=2", off), { mode: "auto", query: "=2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@i foo", off), { mode: "auto", query: "@i foo", field: "", terminalOnly: false });
});

test("regex anchoring rules and malformed patterns", () => {
    assert.equal(S.regexify("firefox"), "^firefox$");
    assert.equal(S.regexify("^org\\.mozilla\\..*$"), "^org\\.mozilla\\..*$");
    assert.equal(S.regexify("a.b"), "^a\\.b$");
    assert.equal(S.matchesRegexList("firefox", ["firefox"]), true);
    assert.equal(S.matchesRegexList("firefox-esr", ["firefox"]), false);
    assert.equal(S.matchesRegexList("org.mozilla.firefox", ["^org\\.mozilla\\..*$"]), true);
    assert.equal(S.matchesRegexList("kitty", ["["]), false);
    assert.equal(S.matchesRegexList("kitty", []), false);
});

test("substring vs fuzzy scoring and field weights", () => {
    assert.equal(S.scoreText("Firefox", "", false), 1);
    assert.ok(S.scoreText("Mozilla Firefox", "firefox", false) > 0);
    assert.ok(S.scoreText("Mozilla Firefox", "fire fox", false) > 0);
    assert.equal(S.scoreText("Firefox", "ffx", false), -1);
    assert.ok(S.scoreText("Firefox", "ffx", true) > 0);
    assert.ok(S.scoreText("Firefox", "fire", true) > S.scoreText("Firefox", "fox", true));
    assert.ok(S.scoreText("Firefox", "fire", true) > S.scoreText("Mozilla Firefox", "fire", true) - 1000);
    assert.equal(S.scoreText("Firefox", "zzz", true), -1);
    assert.ok(S.scoreFields([{ text: "Firefox", weight: 0.9 }, { text: "firefox", weight: 0.1 }], "fire", false) > 0);
    assert.equal(S.scoreFields([{ text: "Firefox", weight: 1 }], "zzz", true), -1);
});

test("app ordering, terminal commands, quoting and frequency state", () => {
    const apps = [
        { name: "Zed", favourite: false, frequency: 5 },
        { name: "Alpha", favourite: true, frequency: 0 },
        { name: "Beta", favourite: false, frequency: 5 },
        { name: "Apple", favourite: false, frequency: 1 }
    ];
    assert.deepEqual(apps.slice().sort(S.compareApps).map(a => a.name), ["Alpha", "Beta", "Zed", "Apple"]);
    assert.deepEqual(S.terminalCommand(["htop", "-d", "1"], ["foot"]), ["foot", "-e", "htop", "-d", "1"]);
    assert.deepEqual(S.terminalCommand(["htop"], []), ["-e", "htop"]);
    assert.equal(S.shellQuote("it's $HOME"), "'it'\\''s $HOME'");
    assert.deepEqual(S.parseFrequencies('{"frequencies":{"a":3,"b":"2","c":-1,"d":0}}'), { a: 3, b: 2, d: 0 });
    assert.deepEqual(S.parseFrequencies("not json"), {});
    assert.deepEqual(S.parseFrequencies(""), {});
    assert.deepEqual(JSON.parse(S.formatFrequencies({ a: 3, b: 2 })), { frequencies: { a: 3, b: 2 } });
});
