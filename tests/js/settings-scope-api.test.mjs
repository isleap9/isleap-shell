import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const config = fs.readFileSync(path.join(root, "quickshell/config/Config.qml"), "utf8");
const appearance = fs.readFileSync(path.join(root, "quickshell/config/Appearance.qml"), "utf8");
const tokensJs = fs.readFileSync(path.join(root, "quickshell/config/Tokens.js"), "utf8");

function functionBody(src, header) {
    const start = src.indexOf(header);
    assert.ok(start >= 0, `missing ${header}`);
    const open = src.indexOf("{", start + header.length);
    assert.ok(open >= 0, `missing body for ${header}`);
    let depth = 0;
    for (let i = open; i < src.length; i++) {
        if (src[i] === "{") depth++;
        else if (src[i] === "}") {
            depth--;
            if (depth === 0)
                return src.slice(open + 1, i);
        }
    }
    assert.fail(`unclosed body for ${header}`);
}

test("Config exposes screen override introspection APIs", () => {
    assert.ok(config.includes("function hasScreenOverride(screenName: string, dottedPath: string): bool"));
    assert.ok(config.includes("function readGlobalPath(dottedPath"));
});

test("hasScreenOverride guards scope, paths and layer errors before delegating", () => {
    const body = functionBody(config, "function hasScreenOverride(screenName: string, dottedPath: string): bool");
    assert.match(body, /screenName\.length\s*===\s*0/);
    assert.match(body, /ScreenConfig\.isValidScreenName\(screenName\)/);
    assert.match(body, /ScreenConfig\.isGlobalOnly\(/);
    assert.match(body, /ScreenConfig\.isObjectPath\(/);
    assert.match(body, /const layer = root\._screenLayers\[screenName\]/);
    assert.match(body, /!layer/);
    assert.match(body, /layer\.loadError/);
    assert.match(body, /root\.readGlobalPath\(/);
    assert.match(body, /ScreenConfig\.hasOverride\(layer\.overrides,\s*path,\s*globalValue\)/);
    assert.match(body, /return false;/);
});

test("readGlobalPath walks adapter properties and rejects missing paths", () => {
    const body = functionBody(config, "function readGlobalPath(dottedPath");
    assert.match(body, /adapter/);
    assert.match(body, /split\("\."\)/);
    assert.match(body, /current\[parts\[i\]\]/);
    assert.match(body, /return undefined;/);
});

test("Appearance exposes token value, write, override and reset APIs", () => {
    assert.ok(appearance.includes("function tokenValue(screenName: string, dottedPath: string): var"));
    assert.ok(appearance.includes("function setToken(screenName: string, dottedPath: string, value): bool"));
    assert.ok(appearance.includes("function hasTokenOverride(screenName: string, dottedPath: string): bool"));
    assert.ok(appearance.includes("function resetOption(screenName, dottedPath): void"));
});

test("tokenValue uses global layer for empty or invalid scope and screen layer otherwise", () => {
    const body = functionBody(appearance, "function tokenValue(screenName: string, dottedPath: string): var");
    assert.match(body, /Tokens\.resolveValue\(path,\s*tokenLayer\.overrides,\s*null,\s*false\)/);
    assert.match(body, /ScreenConfig\.isValidScreenName\(screenName\)/);
    assert.match(body, /root\._ensureTokenLayer\(screenName\)/);
    assert.match(body, /Tokens\.resolveValue\(path,\s*tokenLayer\.overrides,\s*layer \? layer\.overrides : null,\s*true\)/);
});

test("setToken validates values and rejects screen global-only paths and layer errors", () => {
    const body = functionBody(appearance, "function setToken(screenName: string, dottedPath: string, value): bool");
    assert.match(body, /Tokens\.validValue\(path,\s*value\)/);
    assert.match(body, /screenName\.length\s*===\s*0/);
    assert.match(body, /tokenLayer\.loadError/);
    assert.match(body, /tokenLayer\.writeOverrides\(Tokens\.setAtPath\(/);
    assert.match(body, /ScreenConfig\.isValidScreenName\(screenName\)/);
    assert.match(body, /Tokens\.isGlobalOnly\(path\)/);
    assert.match(body, /root\._ensureTokenLayer\(screenName\)/);
    assert.match(body, /layer\.loadError/);
    assert.match(body, /layer\.writeOverrides\(Tokens\.setAtPath\(/);
    assert.match(body, /return false;/);
    assert.match(body, /return true;/);
});

test("hasTokenOverride guards scope, path and screen layer errors", () => {
    const body = functionBody(appearance, "function hasTokenOverride(screenName: string, dottedPath: string): bool");
    assert.match(body, /path\.length\s*===\s*0/);
    assert.match(body, /Tokens\.hasOverride\(tokenLayer\.overrides,\s*path\)/);
    assert.match(body, /ScreenConfig\.isValidScreenName\(screenName\)/);
    assert.match(body, /Tokens\.isGlobalOnly\(path\)/);
    assert.match(body, /root\._screenLayers\[screenName\]/);
    assert.match(body, /layer\.loadError/);
    assert.match(body, /Tokens\.hasOverride\(layer\.overrides,\s*path\)/);
});

test("Tokens writeToken allows global-only paths only on the global layer", () => {
    const body = functionBody(tokensJs, "function writeToken(path, value)");
    assert.match(body, /!layer/);
    assert.match(body, /!validValue\(path,\s*value\)/);
    assert.match(body, /isGlobalOnly\(path\)\s*&&\s*layer\s*!==\s*globalLayer/);
    assert.doesNotMatch(body, /!layer\s*\|\|\s*isGlobalOnly\(path\)/);
    assert.match(body, /layer\.loadError/);
    assert.match(body, /layer\.writeOverrides\(setAtPath\(current,\s*path,\s*value\)\)/);
});
