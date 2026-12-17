import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const rel = "quickshell/services/SettingsScope.qml";
const file = path.join(root, rel);

function read() {
    return fs.readFileSync(file, "utf8");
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

function propertyExpr(src, name) {
    const re = new RegExp(`^[ \\t]*(?:readonly\\s+)?property\\s+[\\w<>]+\\s+${name}\\s*:`, "m");
    const match = re.exec(src);
    assert.ok(match, `missing property ${name}`);
    const start = match.index + match[0].length;
    const rest = src.slice(start);
    const firstLine = rest.split("\n")[0].trim();
    if (firstLine.startsWith("{"))
        return blockAfter(src, start);
    return firstLine;
}

test("SettingsScope is a singleton importing QtQuick, Quickshell and qs.config", () => {
    const src = read();
    assert.match(src, /^pragma Singleton\s*$/m);
    assert.match(src, /^import QtQuick\s*$/m);
    assert.match(src, /^import Quickshell\s*$/m);
    assert.match(src, /^import qs\.config\s*$/m);
    assert.match(src, /^Singleton\s*\{/m);
    assert.match(src, /\bid:\s*root\b/);
    const lines = src.endsWith("\n") ? src.slice(0, -1).split("\n").length : src.split("\n").length;
    assert.ok(lines <= 300, `${rel}: ${lines} lines`);
});

test("screens derive reactive names from Quickshell.screens and fall back to Global", () => {
    const src = read();
    const screens = propertyExpr(src, "screens");
    assert.match(screens, /\(Quickshell\.screens \|\| \[\]\)/);
    assert.match(screens, /\.map\(s => String\(s && s\.name \? s\.name : ""\)\)/);
    assert.match(screens, /\.filter\(n => n\.length > 0\)/);

    const connectionsStart = src.indexOf("Connections {");
    assert.ok(connectionsStart >= 0, "missing Connections block");
    const connections = blockAfter(src, connectionsStart);
    assert.match(connections, /target:\s*Quickshell/);
    assert.match(connections, /function\s+onScreensChanged\(\)/);
    assert.match(connections, /root\.screens\.indexOf\(root\.screen\)\s*===\s*-1/);
    assert.match(connections, /root\.screen\s*=\s*""/);

    assert.match(src, /onScreenChanged\s*:\s*\{/);
});

test("scope bindings resolve config, tokens, errors and readOnly", () => {
    const src = read();

    const isScreen = propertyExpr(src, "isScreen");
    assert.match(isScreen, /root\.screen\.length\s*>\s*0/);

    const config = propertyExpr(src, "config");
    assert.match(config, /root\.isScreen\s*\?\s*Config\.forScreen\(root\.screen\)\s*:\s*Config\b/);

    const tokens = propertyExpr(src, "tokens");
    assert.match(tokens, /Appearance\.forScreen\(root\.screen\)/);

    const configError = propertyExpr(src, "configError");
    assert.match(configError, /root\.config/);
    assert.match(configError, /Config\.screenError\(root\.screen\)/);

    const tokenError = propertyExpr(src, "tokenError");
    assert.match(tokenError, /root\.tokens/);
    assert.match(tokenError, /Appearance\.screenError\(root\.screen\)/);

    const error = propertyExpr(src, "error");
    assert.ok(error.includes('"config.json: "'), "missing config.json prefix");
    assert.ok(error.includes('"tokens.json: "'), "missing tokens.json prefix");
    assert.match(error, /root\.configError/);
    assert.match(error, /root\.tokenError/);

    const readOnly = propertyExpr(src, "readOnly");
    assert.match(readOnly, /root\.isScreen\s*&&\s*root\.error\.length\s*>\s*0/);
});

test("select only accepts known screens and falls back to Global", () => {
    const src = read();
    const body = functionBody(src, "function select(name: string): void");
    assert.match(body, /const candidate = String\(name \|\| ""\)/);
    assert.match(body, /root\.screens\.indexOf\(candidate\)\s*!==\s*-1\s*\?\s*candidate\s*:\s*""/);
    assert.match(body, /root\.screen\s*=/);
});

test("isGlobalOnly and isOverridden dispatch on kind", () => {
    const src = read();

    const globalOnly = functionBody(src, "function isGlobalOnly(kind: string, path: string): bool");
    assert.match(globalOnly, /kind === "token" \? Appearance\.isGlobalOnly\(path\) : Config\.isGlobalOnly\(path\)/);

    const overridden = functionBody(src, "function isOverridden(kind: string, path: string): bool");
    assert.match(overridden, /if \(kind === "token"\)/);
    assert.match(overridden, /return Appearance\.hasTokenOverride\(root\.screen, path\)/);
    assert.match(overridden, /if \(!root\.isScreen\)/);
    assert.match(overridden, /return false;/);
    assert.match(overridden, /return Config\.hasScreenOverride\(root\.screen, path\)/);
});

test("resetOverride dispatches to Config or Appearance reset APIs", () => {
    const src = read();
    const body = functionBody(src, "function resetOverride(kind: string, path: string): void");
    assert.match(body, /if \(kind === "token"\)/);
    assert.match(body, /if \(!root\.isOverridden\("token", path\)\)/);
    assert.match(body, /Appearance\.resetOption\(root\.screen, path\)/);
    assert.match(body, /if \(!root\.isScreen \|\| !root\.isOverridden\("config", path\)\)/);
    assert.match(body, /Config\.resetScreenOption\(root\.screen, path\)/);
    const tokenIndex = body.indexOf("Appearance.resetOption(root.screen, path)");
    const configIndex = body.indexOf("Config.resetScreenOption(root.screen, path)");
    assert.ok(tokenIndex >= 0 && configIndex > tokenIndex, "token and config branches not separated");
});

test("resetMonitor resets both overlays only in screen scope", () => {
    const src = read();
    const body = functionBody(src, "function resetMonitor(): void");
    assert.match(body, /if \(!root\.isScreen\)\s*return;/);
    assert.match(body, /Config\.resetScreen\(root\.screen\)/);
    assert.match(body, /Appearance\.resetScreen\(root\.screen\)/);
    const configIndex = body.indexOf("Config.resetScreen(root.screen)");
    const appearanceIndex = body.indexOf("Appearance.resetScreen(root.screen)");
    assert.ok(configIndex >= 0 && appearanceIndex > configIndex);
});

test("tokenValue and setToken forward to Appearance for the active scope", () => {
    const src = read();
    const value = functionBody(src, "function tokenValue(path: string): var");
    assert.match(value, /return Appearance\.tokenValue\(root\.screen, path\)/);
    const set = functionBody(src, "function setToken(path: string, value): bool");
    assert.match(set, /return Appearance\.setToken\(root\.screen, path, value\)/);
});
