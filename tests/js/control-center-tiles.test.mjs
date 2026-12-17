import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const tiles = fs.readFileSync(path.join(root, "quickshell/modules/drawers/ControlCenterTiles.qml"), "utf8");
const daemon = fs.readFileSync(path.join(root, "quickshell/daemons/IdleInhibit.qml"), "utf8");

test("control center has a Caffeine tile wired to the idle inhibitor", () => {
    assert.match(tiles, /import qs\.daemons/);
    const match = tiles.match(/Tile\s*\{[^}]*label:\s*"Caffeine"[^}]*\}/);
    assert.ok(match, "expected a Tile labeled Caffeine");
    assert.match(match[0], /checked:\s*IdleInhibit\.(active|inhibitIdle)/);
    assert.match(match[0], /onToggled:\s*IdleInhibit\.toggle\(\)/);
});

test("IdleInhibit exposes toggle() on the daemon and uses it from IPC", () => {
    const rootApi = daemon.split("IpcHandler {")[0];
    assert.match(rootApi, /function toggle\(\): void/);
    assert.match(daemon, /function toggle\(\): void \{\s*root\.toggle\(\);\s*\}/);
});
