import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const C = loadQmlLibrary(path.join(dir, "ClipboardParse.js"), ["parseList", "copyCommand", "deleteCommand", "filterEntries"]);
const S = loadQmlLibrary(path.join(dir, "SchemeParse.js"), ["parseList", "parseCurrent", "variantsList", "probeFailure", "failureMessage"]);
const Q = loadQmlLibrary(path.join(dir, "QalcParse.js"), [
    "qalcCommand", "parseOutput", "startEvaluation", "applyLocal", "applyOutput", "displayText", "isCopyable"
]);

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

test("scheme probe and failure helpers surface clear errors", () => {
    assert.equal(S.probeFailure(0), "");
    assert.ok(S.probeFailure(1).length > 0);
    assert.equal(S.failureMessage(0, "", "", "fallback"), "");
    assert.equal(S.failureMessage(2, "", "  boom  ", "fallback"), "boom");
    assert.equal(S.failureMessage(2, "stdout msg", "", "fallback"), "stdout msg");
    assert.equal(S.failureMessage(2, "", "", "fallback"), "fallback");
});

test("qalc evaluation clears stale results while pending and discards stale output", () => {
    const first = Q.startEvaluation({ requestId: 0 }, "2+2");
    assert.equal(first.pending, true);
    assert.equal(first.expression, "2+2");
    assert.equal(first.result, "");
    assert.equal(first.rawResult, "");
    assert.equal(Q.displayText(first), "Calculating...");
    assert.equal(Q.isCopyable(first), false);

    const done = Q.applyOutput(first, first.requestId, "2+2", 0, "4\n", "");
    assert.equal(done.pending, false);
    assert.equal(done.result, "4");
    assert.equal(done.rawResult, "4");
    assert.equal(Q.displayText(done), "4");
    assert.equal(Q.isCopyable(done), true);

    const second = Q.startEvaluation(done, "3*3");
    assert.equal(second.pending, true);
    assert.equal(second.result, "");
    assert.equal(second.rawResult, "");
    assert.equal(Q.displayText(second), "Calculating...");
    assert.equal(Q.isCopyable(second), false);
    assert.equal(Q.applyOutput(second, done.requestId, "2+2", 0, "4\n", ""), null);

    const applied = Q.applyOutput(second, second.requestId, "3*3", 0, "9\n", "");
    assert.equal(applied.result, "9");
    assert.equal(Q.isCopyable(applied), true);

    const empty = Q.startEvaluation(applied, "  ");
    assert.equal(empty.expression, "");
    assert.equal(empty.pending, false);
    assert.equal(empty.result, "");
    assert.equal(empty.rawResult, "");
    assert.equal(Q.displayText(empty), "Type an expression to calculate");

    const localError = Q.applyLocal(Q.startEvaluation({ requestId: 0 }, "nope"), "", false);
    assert.equal(localError.pending, false);
    assert.equal(localError.error, true);
    assert.equal(Q.displayText(localError), "Invalid expression");
    assert.equal(Q.isCopyable(localError), false);
});
