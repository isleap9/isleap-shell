import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/config");
const S = loadQmlLibrary(path.join(dir, "ScreenConfig.js"), [
    "isValidScreenName", "isObjectPath", "isGlobalOnly", "parseLayerText",
    "getAtPath", "setAtPath", "deleteAtPath", "sameKind", "resolveOverride", "hasOverride", "makeRoot"
]);

test("screen names reject traversal and empty", () => {
    for (const ok of ["DP-1", "eDP-1", "HDMI-A-1", "DP_2", "DP.1"]) assert.equal(S.isValidScreenName(ok), true, ok);
    for (const bad of ["", ".", "..", "../DP-1", "DP/1", "DP\\1", "DP..1", " DP-1",
        null, undefined, 1, true, {}, []]) assert.equal(S.isValidScreenName(bad), false, String(bad));
    assert.equal(S.isObjectPath("bar.workspaces"), true);
    assert.equal(S.isObjectPath("bar.edge"), false);
    assert.equal(S.isObjectPath("bogus"), false);
});

test("global-only table matches Caelestia-style rules", () => {
    const global = ["monitors.barHidden", "services.weather", "fileManager.view", "theming.apply.kitty", "keybinds",
        "appearance.mode", "appearance.transparency.enabled", "appearance.wallpaperDir",
        "general.apps.terminal", "general.idle.lockBeforeSleep", "general.battery.criticalLevel",
        "bar.workspaces.ignoredTags", "bar.workspaces.windowIcons", "bar.tray.hiddenIcons", "bar.tray.iconSubs",
        "launcher.actions", "launcher.useFuzzy.apps", "launcher.prefixes.actions", "launcher.favouriteApps",
        "launcher.hiddenApps", "launcher.enableDangerousActions", "launcher.vimKeybinds", "launcher.specialPrefix",
        "launcher.wallpapers.dir", "dashboard.weather.city", "dashboard.resources.intervalMs", "dashboard.mediaUpdateInterval",
        "notifications.doNotDisturb", "notifications.expire", "notifications.fullscreen", "notifications.actionOnClick",
        "notifications.fullscreenExpireTimeout", "notifications.timeoutMs", "utilities.toasts.configLoaded",
        "utilities.vpn.enabled", "utilities.gameMode.options", "lock.enabled", "lock.faceAuthProvider",
        "lock.enableSessionControls", "nexus.networkRescanInterval", "paths.lyricsDir"];
    const overridable = ["appearance.frameThickness", "appearance.frameRadius", "appearance.fontUi", "appearance.fontMono",
        "general.showOverFullscreen", "general.mediaGifSpeedAdjustment", "general.sessionGifSpeed",
        "bar.edge", "bar.workspaces.showWindows", "bar.tray.background", "background.enabled",
        "launcher.maxResults", "launcher.wallpapers.columns", "dashboard.enabled", "dashboard.resources.show",
        "notifications.position", "notifications.openExpanded", "utilities.enabled", "utilities.quickToggles",
        "lock.hidden", "lock.hideNotifs", "nexus.wallpapersPerRow", "paths.mediaGif", "osd.enabled",
        "session.commands", "sidebar.enabled", "drawers.openOnHover"];
    for (const p of global) assert.equal(S.isGlobalOnly(p), true, p);
    for (const p of overridable) assert.equal(S.isGlobalOnly(p), false, p);
    assert.equal(S.isGlobalOnly("bar"), false);
});

test("path helpers clone, replace, preserve and prune", () => {
    assert.deepEqual(S.setAtPath({}, "bar.edge", "top"), { bar: { edge: "top" } });
    assert.deepEqual(S.setAtPath({ bar: { thickness: 80, bogus: 1 } }, "bar.edge", "top"),
        { bar: { thickness: 80, bogus: 1, edge: "top" } });
    assert.deepEqual(S.setAtPath({ bar: 3 }, "bar.edge", "top"), { bar: { edge: "top" } });
    assert.deepEqual(S.deleteAtPath({ bar: { edge: "top", workspaces: { active: true } } }, "bar.workspaces.active"),
        { bar: { edge: "top" } });
    assert.deepEqual(S.deleteAtPath({ bar: { edge: "top" } }, "bar.missing"), { bar: { edge: "top" } });
    assert.equal(S.getAtPath({ bar: 3 }, "bar.edge"), undefined);
});

test("layer parse and override validation", () => {
    assert.deepEqual(S.parseLayerText(""), { ok: true, value: {}, error: "" });
    assert.deepEqual(S.parseLayerText(" \n"), { ok: true, value: {}, error: "" });
    assert.equal(S.parseLayerText('{"bar":{"edge":"top"}}').ok, true);
    for (const bad of ["{", "[]", "null", '"x"', "3"]) assert.equal(S.parseLayerText(bad).ok, false, bad);
    assert.equal(S.parseLayerText("[]").error.length > 0, true);
    const raw = { bar: { edge: "top", thickness: "wide" } };
    assert.equal(S.sameKind(64, 80), true);
    assert.equal(S.sameKind(64, "wide"), false);
    assert.equal(S.sameKind(null, "anything"), true);
    assert.equal(S.sameKind([], ["a"]), true);
    assert.equal(S.sameKind({}, []), false);
    assert.deepEqual(S.resolveOverride(raw, "bar.edge", "left"), { hit: true, value: "top" });
    assert.equal(S.resolveOverride(raw, "bar.thickness", 64).hit, false);
    assert.equal(S.resolveOverride({ bar: 3 }, "bar.edge", "left").hit, false);
});

test("hasOverride reports effective overrides with matching JSON kind", () => {
    assert.equal(S.hasOverride({ bar: { edge: "top" } }, "bar.edge", "left"), true);
    assert.equal(S.hasOverride({ bar: { edge: "top" } }, "bar.edge", "left") === true, true);
    assert.equal(S.hasOverride({ bar: { edge: 3 } }, "bar.edge", "left"), false);
    assert.equal(S.hasOverride({ bar: { edge: "top" } }, "bar.missing", "left"), false);
    assert.equal(S.hasOverride({}, "bar.edge", "left"), false);
    assert.equal(S.hasOverride(null, "bar.edge", "left"), false);
    assert.equal(S.hasOverride([], "bar.edge", "left"), false);
    assert.equal(S.hasOverride({ bar: { thickness: 80 } }, "bar.thickness", 64), true);
    assert.equal(S.hasOverride({ bar: { autoHide: true } }, "bar.autoHide", false), true);
    assert.equal(S.hasOverride({ bar: { autoHide: true } }, "bar.autoHide", "false"), false);
    assert.equal(S.hasOverride({ bar: { workspaces: { activeIndicator: false } } },
        "bar.workspaces.activeIndicator", true), true);
    assert.equal(S.hasOverride({ "bar.edge": "top" }, "bar.edge", "left"), false);
});

test("proxy reads/writes, global-only, wrong-type parents and read-only fallback", () => {
    const globalRoot = {
        bar: { edge: "left", thickness: 64, workspaces: { activeIndicator: true }, modules: ["launcher"] },
        appearance: { frameRadius: 28, frameThickness: 12 },
        monitors: { barHidden: ["DP-2"] },
        services: { weather: false }
    };
    const layer = {
        overrides: { bar: { edge: "top", thickness: "wide" } },
        loadError: "",
        writeOverrides(next) { this.written = next; this.overrides = next; }
    };
    const cfg = S.makeRoot(globalRoot, layer);
    assert.equal(cfg.bar.edge, "top");
    assert.equal(cfg.bar.thickness, 64);
    assert.equal(cfg.bar.workspaces.activeIndicator, true);
    assert.deepEqual(cfg.bar.modules, ["launcher"]);
    assert.equal(cfg.monitors.barHidden.length, 1);

    cfg.bar.edge = "bottom";
    assert.deepEqual(layer.written, { bar: { edge: "bottom", thickness: "wide" } });
    cfg.bar.workspaces.activeIndicator = false;
    assert.deepEqual(layer.written, { bar: { edge: "bottom", thickness: "wide", workspaces: { activeIndicator: false } } });
    assert.equal(cfg.services.weather, false);
    cfg.services.weather = true; // global-only write ignored
    assert.equal(cfg.services.weather, false);
    assert.deepEqual(layer.written.bar.edge, "bottom");
    const before = JSON.stringify(layer.written);
    cfg.bar.bogus = 1; // unknown key ignored
    assert.equal(JSON.stringify(layer.written), before);

    const objectPathLayer = { overrides: {}, loadError: "", writeOverrides(n) { this.written = n; this.overrides = n; } };
    const objectPath = S.makeRoot(globalRoot, objectPathLayer);
    objectPath.bar = 3;
    assert.equal(objectPathLayer.written, undefined);
    assert.equal(JSON.stringify(objectPathLayer.overrides), "{}");
    objectPath.bar = { edge: "top" };
    assert.deepEqual(objectPathLayer.written, { bar: { edge: "top" } });

    const wrongParentLayer = { overrides: { bar: 3 }, loadError: "", writeOverrides(n) { this.written = n; } };
    const wrongParent = S.makeRoot(globalRoot, wrongParentLayer);
    assert.equal(wrongParent.bar.edge, "left");
    wrongParent.bar.edge = "top";
    assert.deepEqual(wrongParentLayer.written, { bar: { edge: "top" } });

    const readOnly = S.makeRoot(globalRoot, null);
    assert.equal(readOnly.bar.edge, "left");
    readOnly.bar.edge = "top";
    assert.equal(readOnly.bar.edge, "left");

    const errorLayer = { overrides: {}, loadError: "bad json", writeOverrides() { throw new Error("must not write"); } };
    const errored = S.makeRoot(globalRoot, errorLayer);
    errored.bar.edge = "top";
    assert.equal(errored.bar.edge, "left");
});
