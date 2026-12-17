import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const config = fs.readFileSync(path.join(root, "quickshell/config/Config.qml"), "utf8");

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
