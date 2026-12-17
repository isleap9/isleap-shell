import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("Keybinds exposes sidebar and utilities drawer actions", () => {
    const src = read("quickshell/services/Keybinds.qml");
    assert.match(src, /id:\s*"sidebar"[\s\S]*?label:\s*"Notifications sidebar"[\s\S]*?defaultKey:\s*"SUPER \+ N"[\s\S]*?args:\s*"shell drawers toggle sidebar"/);
    assert.match(src, /id:\s*"utilities"[\s\S]*?label:\s*"Utilities"[\s\S]*?defaultKey:\s*""[\s\S]*?args:\s*"shell drawers toggle utilities"/);
    assert.match(src, /id:\s*"showall"[\s\S]*?args:\s*"shell drawers toggle controlcenter"/);
});

test("README shell tokens example is valid JSON", () => {
    const src = read("README.md");
    const match = src.match(/All keys and built-in defaults:\n\n```json\n([\s\S]*?)\n```/);
    assert.ok(match, "tokens example block not found");
    const parsed = JSON.parse(match[1]);
    assert.equal(parsed.anim.curves.emphasized.length, 12);
});

test("README documents sidebar, utilities and background parity features", () => {
    const src = read("README.md");
    for (const needle of [
        "drawers toggle sidebar",
        "drawers toggle utilities",
        "SUPER + N",
        "notification sidebar",
        "utilities panel",
        "status toasts",
        "desktop clock",
        "visualiser",
        "background.wallpaperEnabled",
        "background.wallpaperTransition",
        "blur"
    ])
        assert.ok(src.includes(needle), needle);
});
