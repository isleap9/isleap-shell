import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

function walk(dir, out = []) {
    const full = path.join(root, dir);
    if (!fs.existsSync(full))
        return out;
    for (const entry of fs.readdirSync(full, { withFileTypes: true })) {
        const rel = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(rel, out);
        else if (entry.name.endsWith(".qml")) out.push(rel);
    }
    return out;
}

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function codeOnly(src) {
    return src.split("\n").map(line => {
        const i = line.indexOf("//");
        return i >= 0 ? line.slice(0, i) : line;
    }).join("\n");
}

function assertNoDirectTokens(dir) {
    for (const file of walk(dir)) {
        assert.doesNotMatch(codeOnly(read(file)), /Appearance\.(?:fonts|radii|spacing)\./, `${file} uses global tokens`);
    }
}

test("shared components use screen-resolved per-monitor tokens", () => {
    for (const file of walk("quickshell/components")) {
        const src = read(file);
        if (/screenTokens\.(?:fonts|radii|spacing)\./.test(src))
            assert.match(src, /property\s+var\s+screenTokens\s*:/, `${file} missing screenTokens property`);
    }
    assertNoDirectTokens("quickshell/components");
});

function assertNoDirectConfig(dir) {
    for (const file of walk(dir)) {
        const src = codeOnly(read(file));
        assert.doesNotMatch(src, /\bConfig\.(?!forScreen\b)/, `${file} reads global Config directly`);
    }
}

test("frame and bar resolve per-screen config and tokens", () => {
    assertNoDirectTokens("quickshell/modules/frame");
    assertNoDirectConfig("quickshell/modules/frame");
    for (const rel of ["quickshell/modules/frame/Frame.qml", "quickshell/modules/frame/Reserve.qml",
        "quickshell/modules/frame/Bar.qml", "quickshell/modules/frame/bar/Workspaces.qml"])
        assert.ok(read(rel).includes("Config.forScreen"), rel);
});
