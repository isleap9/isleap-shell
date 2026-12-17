import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const A = loadQmlLibrary(path.join(dir, "LauncherActions.js"), [
    "defaultActions", "normalizeActions", "actionQueryText", "actionMode", "autocompleteText"
]);

test("default actions match the contract table and dangerous gating", () => {
    const list = A.defaultActions("/repo/isleap");
    assert.deepEqual(Array.from(list).map(a => a.id), [
        "default:calc", "default:scheme", "default:wallpaper", "default:variant",
        "default:random", "default:light", "default:dark", "default:shutdown",
        "default:reboot", "default:logout", "default:lock", "default:sleep",
        "default:settings", "isleap:controlcenter", "isleap:files", "isleap:reload-hyprland"
    ]);
    const byId = Object.fromEntries(list.map(a => [a.id, a]));
    assert.deepEqual(Array.from(byId["default:random"].command), ["/repo/isleap", "wallpaper", "-r"]);
    assert.deepEqual(Array.from(byId["default:lock"].command), ["/repo/isleap", "lock"]);
    assert.deepEqual(Array.from(byId["default:settings"].command), ["/repo/isleap", "shell", "settings", "open"]);
    assert.equal(byId["default:shutdown"].dangerous, true);
    assert.equal(byId["default:lock"].dangerous, false);
    assert.equal(A.normalizeActions([], false, "/repo/isleap").some(a => a.dangerous), false);
    assert.equal(A.normalizeActions([], true, "/repo/isleap").some(a => a.id === "default:shutdown"), true);
});

test("config actions replace defaults, normalize fields and gate danger", () => {
    const cfg = [
        { name: "Safe", command: ["echo", "hi"], icon: "terminal", description: "Says hi" },
        { name: "Bad", command: ["rm", "-rf"], dangerous: true },
        { name: "Disabled", enabled: false, command: ["true"] },
        { command: [] }
    ];
    const enabled = A.normalizeActions(cfg, false, "");
    assert.deepEqual(Array.from(enabled).map(a => [a.id, a.name, a.icon]), [
        ["custom:0", "Safe", "terminal"],
        ["custom:3", "Unnamed", "help_outline"]
    ]);
    assert.deepEqual(Array.from(enabled[0].command), ["echo", "hi"]);
    assert.equal(enabled[0].dangerous, false);
    assert.equal(A.normalizeActions(cfg, true, "").length, 3);
});

test("action query text and command modes", () => {
    assert.equal(A.actionQueryText({ name: "Lock", description: "Lock session", command: ["isleap", "lock"] }), "Lock Lock session isleap lock");
    assert.deepEqual(A.actionMode(["autocomplete", "calc"]), { type: "autocomplete", sub: "calc" });
    assert.deepEqual(A.actionMode(["autocomplete", "bogus"]), { type: "none" });
    assert.deepEqual(A.actionMode(["setMode", "dark"]), { type: "setMode", mode: "dark" });
    assert.deepEqual(A.actionMode(["setMode", "purple"]), { type: "none" });
    assert.deepEqual(A.actionMode(["poweroff"]), { type: "exec" });
    assert.deepEqual(A.actionMode([]), { type: "none" });
    assert.equal(A.autocompleteText(">", "calc"), ">calc ");
    assert.equal(A.autocompleteText("!", "wallpaper"), "!wallpaper ");
    assert.equal(A.autocompleteText(">", "bogus"), "");
});
