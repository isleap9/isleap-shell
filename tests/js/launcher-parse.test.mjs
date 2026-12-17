import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const C = loadQmlLibrary(path.join(dir, "ClipboardParse.js"), ["parseList", "copyCommand", "deleteCommand", "filterEntries"]);
const S = loadQmlLibrary(path.join(dir, "SchemeParse.js"), ["parseList", "parseCurrent", "variantsList"]);
const Q = loadQmlLibrary(path.join(dir, "QalcParse.js"), ["qalcCommand", "parseOutput"]);

test("clipboard list parsing, commands and filtering", () => {
    const entries = C.parseList("12\tfirst line\n34\tsecond\\twith tab\nbad\n  \n56\t quoted 'text' \n");
    assert.deepEqual(Array.from(entries), [
        { id: "12", preview: "first line", line: "12\tfirst line" },
        { id: "34", preview: "second\\twith tab", line: "34\tsecond\\twith tab" },
        { id: "56", preview: " quoted 'text' ", line: "56\t quoted 'text' " }
    ]);
    assert.deepEqual(C.copyCommand(entries[0]), ["sh", "-c", "cliphist decode 12 | wl-copy"]);
    assert.deepEqual(C.copyCommand({ id: "1; rm -rf /" }), ["sh", "-c", ""]);
    const del = C.deleteCommand(entries[2]);
    assert.equal(del[0], "sh");
    assert.ok(del[2].includes("| cliphist delete"));
    assert.ok(del[2].includes("quoted"));
    assert.deepEqual(C.filterEntries(entries, "FIRST").map(e => e.id), ["12"]);
    assert.equal(C.filterEntries(entries, "").length, 3);
});

test("scheme list/current parsing and variants list", () => {
    const json = JSON.stringify({
        nord: { default: { surface: "123456", primary: "abcdef" } },
        catppuccin: { mocha: { surface: "111111", primary: "222222" }, latte: { surface: "eeeeee", primary: "333333" } }
    });
    const list = S.parseList(json);
    assert.deepEqual(Array.from(list).map(e => `${e.name}:${e.flavour}`), ["catppuccin:latte", "catppuccin:mocha", "nord:default"]);
    assert.equal(list[0].colours.surface, "eeeeee");
    assert.deepEqual(S.parseList("not json"), []);
    assert.deepEqual(S.parseCurrent("catppuccin\nmocha\nvibrant\n"), { name: "catppuccin", flavour: "mocha", variant: "vibrant" });
    assert.deepEqual(S.parseCurrent(""), { name: "", flavour: "", variant: "" });
    const variants = S.variantsList();
    assert.equal(variants.length, 9);
    assert.deepEqual(Array.from(variants).map(v => v.variant), [
        "vibrant", "tonalspot", "expressive", "fidelity", "content",
        "fruitsalad", "rainbow", "neutral", "monochrome"
    ]);
    assert.ok(variants[0].name.length > 0 && variants[0].icon.length > 0 && variants[0].description.length > 0);
});

test("qalc command and output parsing", () => {
    assert.deepEqual(Q.qalcCommand("2 + 2"), ["qalc", "-t", "-set", "unicode off", "2 + 2"]);
    assert.deepEqual(Q.parseOutput("4\n", "", 0), { result: "4", raw: "4", error: false });
    assert.deepEqual(Q.parseOutput("\u001b[32m4\u001b[0m\n", "", 0), { result: "4", raw: "4", error: false });
    assert.equal(Q.parseOutput("1 / 0\n", "", 0).result, "1 / 0");
    assert.equal(Q.parseOutput("", "error: unknown expression\n", 1).error, true);
    assert.equal(Q.parseOutput("warning: something odd\n7\n", "", 0).error, true);
    assert.equal(Q.parseOutput("", "", 1).error, true);
});
