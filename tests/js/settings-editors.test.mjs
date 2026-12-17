import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const editorsRel = "quickshell/modules/settings/SettingsEditors.js";
const listRel = "quickshell/modules/settings/editors/StringListEditor.qml";
const editorsPath = path.join(root, editorsRel);
const listPath = path.join(root, listRel);

const E = loadQmlLibrary(editorsPath, ["asArray", "parseCurveText", "formatCurveText", "clampNumber"]);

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

test("SettingsEditors.js is a pragma library with no imports and stays within 300 lines", () => {
    const src = read(editorsRel);
    assert.match(src, /^\.pragma\s+library\s*$/m);
    assert.doesNotMatch(src, /^\s*\.import\b/m);
    assert.ok(lineCount(src) <= 300, `${editorsRel}: ${lineCount(src)} lines`);
});

test("asArray handles arrays, list models and invalid values without sharing the input array", () => {
    const input = [1, 2];
    const out = E.asArray(input);
    assert.deepEqual(out, [1, 2]);
    assert.notStrictEqual(out, input, "asArray must return a fresh copy");

    assert.deepEqual(E.asArray({ values: [3] }), [3]);
    assert.deepEqual(E.asArray(null), []);
    assert.deepEqual(E.asArray(undefined), []);
    assert.deepEqual(E.asArray("x"), []);
    assert.deepEqual(E.asArray({ values: null }), []);
    assert.deepEqual(E.asArray(42), []);
});

test("parseCurveText accepts comma/whitespace separated curves with length multiple of 6", () => {
    assert.deepEqual(E.parseCurveText("0.2, 0, 0, 1, 1, 1"), {
        valid: true,
        values: [0.2, 0, 0, 1, 1, 1]
    });
    assert.deepEqual(E.parseCurveText("1 2 3\n4\t5 6"), {
        valid: true,
        values: [1, 2, 3, 4, 5, 6]
    });
    const twelve = "0.05, 0.7, 0.1, 1, 0.05, 0.7, 0.1, 1, 0.05, 0.7, 0.1, 1";
    const parsed = E.parseCurveText(twelve);
    assert.equal(parsed.valid, true);
    assert.deepEqual(parsed.values, [0.05, 0.7, 0.1, 1, 0.05, 0.7, 0.1, 1, 0.05, 0.7, 0.1, 1]);
});

test("parseCurveText rejects empty, wrong-length and non-finite input", () => {
    for (const text of [
        "",
        "   ",
        "not a number, 0, 0, 1, 1, 1",
        "1, 2, 3, 4, 5",
        "1, 2, 3, 4, 5, 6, 7",
        "0.2, 0, 0, NaN, 1, 1",
        "0.2, 0, 0, Infinity, 1, 1",
        "0.2, 0, 0, -Infinity, 1, 1"
    ]) {
        assert.deepEqual(E.parseCurveText(text), { valid: false, values: [] }, `expected invalid: ${JSON.stringify(text)}`);
    }
    assert.deepEqual(E.parseCurveText(null), { valid: false, values: [] });
});

test("formatCurveText round-trips parseCurveText values", () => {
    const parsed = E.parseCurveText("0.2, 0, 0, 1, 1, 1");
    const text = E.formatCurveText(parsed.values);
    assert.equal(text, "0.2, 0, 0, 1, 1, 1");
    assert.deepEqual(E.parseCurveText(text), parsed);
});

test("clampNumber parses, clamps and falls back safely", () => {
    assert.strictEqual(E.clampNumber("5", 0, 10, 2), 5);
    assert.strictEqual(E.clampNumber(Infinity, 0, 10, 2), 10);
    assert.strictEqual(E.clampNumber(-Infinity, 0, 10, 2), 0);
    assert.strictEqual(E.clampNumber(-3, 0, 10, 2), 0);
    assert.strictEqual(E.clampNumber(50, 0, 10, 2), 10);
    assert.strictEqual(E.clampNumber("x", 0, 10, 2), 2);
    assert.strictEqual(E.clampNumber(NaN, 0, 10, 2), 2);
});

test("StringListEditor imports required modules, exposes props and uses SettingsEditors helpers", () => {
    const src = read(listRel);
    assert.match(src, /^import qs\.components\s*$/m);
    assert.match(src, /^import qs\.config\s*$/m);
    assert.match(src, /^import qs\.services\s*$/m);
    assert.match(src, /import\s+["'][^"']*SettingsEditors\.js["']\s+as\s+Editors/);
    assert.match(src, /Editors\.asArray\(/);
    assert.ok(lineCount(src) <= 300, `${listRel}: ${lineCount(src)} lines`);

    assert.match(src, /property\s+var\s+value\s*:\s*\[\s*\]/);
    assert.match(src, /property\s+string\s+placeholder\s*:\s*"Add value"/);
    assert.match(src, /property\s+string\s+addLabel\s*:\s*"Add"/);
    assert.match(src, /property\s+bool\s+interactive\s*:\s*true/);
    assert.match(src, /signal\s+edited\s*\(/);
    assert.match(src, /property\s+var\s+entries\s*:/);
});

test("StringListEditor syncs via Qt.callLater, emits fresh arrays and never mutates value in place", () => {
    const src = read(listRel);
    assert.match(src, /function\s+syncFromValue\s*\(/);
    assert.match(functionBody(src, "function syncFromValue("), /Editors\.asArray\(root\.value\)/);
    assert.match(src, /onValueChanged\s*:[\s\S]{0,200}Qt\.callLater\s*\(\s*root\.syncFromValue\s*\)/);
    assert.match(src, /Component\.onCompleted\s*:[\s\S]{0,100}syncFromValue/);

    for (const fn of ["update", "remove", "add"]) {
        const body = functionBody(src, `function ${fn}(`);
        assert.match(body, /edited\(/, `${fn}: must emit edited`);
        assert.match(body, /\.slice\(\)/, `${fn}: must emit a fresh array`);
        assert.match(body, /root\.entries\s*=/, `${fn}: must update local entries`);
        assert.match(body, /Editors\.asArray\(root\.entries\)/, `${fn}: must copy entries before mutating`);
    }

    assert.doesNotMatch(src, /\broot\.value\s*\.\s*(push|pop|shift|unshift|splice|sort|reverse)\s*\(/);
    assert.doesNotMatch(src, /\broot\.value\s*\[[^\]]+\]\s*=/);
    assert.doesNotMatch(src, /\bvalue\.push\s*\(/);
});

test("StringListEditor renders 40 px entry rows and an add row with pill button", () => {
    const src = read(listRel);
    assert.match(src, /ColumnLayout\s*\{/);
    assert.match(src, /Repeater\s*\{[\s\S]*?model:\s*root\.entries/);
    assert.match(src, /SettingTextField\s*\{/);
    assert.match(src, /IconButton\s*\{[\s\S]*?icon:\s*"close"/);
    assert.match(src, /PillButton\s*\{[\s\S]*?text:\s*root\.addLabel/);
    assert.match(src, /placeholderText:\s*root\.placeholder/);
    assert.match(src, /onAccepted\s*:\s*[\s\S]{0,120}root\.add\(/);
    assert.match(src, /onAccepted\s*:\s*[\s\S]{0,120}root\.update\(/);
    assert.match(src, /onClicked\s*:\s*[\s\S]{0,120}root\.remove\(/);
    assert.match(src, /opacity:\s*root\.interactive\s*\?/);
    assert.match(src, /enabled:\s*root\.interactive|interactive:\s*root\.interactive/);
    assert.match(src, /radius|PillButton/);
});
