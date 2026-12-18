import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const config = fs.readFileSync(path.join(root, "quickshell/config/Config.qml"), "utf8");
const defaults = fs.readFileSync(path.join(root, "quickshell/modules/settings/SettingsDefaults.js"), "utf8");

test("Config.qml exposes the new sections", () => {
    for (const name of ["general", "background", "osd", "session", "sidebar", "utilities", "lock", "nexus", "paths"])
        assert.match(config, new RegExp(`readonly property alias ${name}: adapter\\.${name}`), name);
    for (const name of ["general", "background", "osd", "session", "sidebar", "utilities", "lock", "nexus", "paths"])
        assert.match(config, new RegExp(`property JsonObject ${name}: JsonObject \\{`), name);
});

test("Config.qml exposes load state", () => {
    assert.ok(config.includes("property bool loaded: false"));
    assert.ok(config.includes('property string loadError: ""'));
});

test("Config.qml declares the new keys with defaults", () => {
    for (const decl of [
        "property JsonObject transparency: JsonObject {",
        "property JsonObject popouts: JsonObject {",
        "property bool showWindowsOnSpecialWorkspaces: true",
        "property int mediaUpdateInterval: 500",
        'property string specialPrefix: "@"',
        "property bool enableDangerousActions: false",
        "property JsonObject useFuzzy: JsonObject {",
        "property var actions: []",
        "property bool expire: true",
        'property string fullscreen: "on"',
        "property int fullscreenExpireTimeout: 2000",
        "property bool actionOnClick: false",
        "property real clearThreshold: 0.3",
        "property int expandThreshold: 20",
        "property int groupPreviewNum: 3",
        "property bool openExpanded: false",
        "property int hideDelay: 2000",
        "property bool enableBrightness: true",
        "property bool enableMicrophone: false",
        "property bool vimKeybinds: false",
        "property int minHoverThreshold: 200",
        "property int maxToasts: 4",
        "property JsonObject toasts: JsonObject {",
        "property JsonObject vpn: JsonObject {",
        "property JsonObject cards: JsonObject {",
        "property var quickToggles:",
        "property JsonObject gameMode: JsonObject {",
        'property string wallpaperTransition: "crossfade"',
        "property JsonObject desktopClock: JsonObject {",
        "property JsonObject visualiser: JsonObject {",
        'property string weatherLocation: ""',
        'property string weatherUnits: "auto"',
        'property string sensorUnits: "celsius"',
        'property string dataUnits: "binary"',
        'property string clockFormat: "auto"',
        'property string gpuType: "auto"',
        "property int visualiserBars: 60",
        "property real audioIncrement: 0.1",
        "property real brightnessIncrement: 0.1",
        "property real maxVolume: 1.0",
        "property bool smartScheme: true",
        'property string defaultPlayer: "Spotify"',
        "property var playerAliases:",
        'property string lyricsBackend: "auto"',
        'property string lyricsDir: "~/Music/Lyrics/"',
        "property var warnLevels:",
        "property int criticalLevel: 3",
        "property var timeouts:",
        "property bool lockBeforeSleep: true",
        "property bool showOverFullscreen: false",
        "property real mediaGifSpeedAdjustment: 300",
        "property real sessionGifSpeed: 0.7",
        'property string faceAuthProvider: "howdy"',
        "property int maxFprintTries: 3"
    ])
        assert.ok(config.includes(decl), decl);
});

test("existing isleap keys are still present", () => {
    for (const decl of ['property string edge: "left"', 'property string workspaceStyle: "shapes"',
        'property string schemeName: "dynamic"', 'property string mode: "dark"', "property bool weather: false"])
        assert.ok(config.includes(decl), decl);
});

test("SettingsDefaults.js mirrors the new sections", () => {
    for (const name of ["general", "background", "osd", "session", "sidebar", "utilities", "lock", "nexus", "paths"])
        assert.match(defaults, new RegExp(`var ${name} = \\{`), name);
    assert.match(defaults, /weatherUnits: "auto"/);
    assert.match(defaults, /visualiserBars: 60/);
});

test("SettingsDefaults.js mirrors appearance font family defaults from Config.qml", () => {
    assert.ok(config.includes('property string fontUi: "Rubik"'));
    assert.ok(config.includes('property string fontMono: "JetBrains Mono"'));
    assert.match(defaults, /fontUi: "Rubik"/);
    assert.match(defaults, /fontMono: "JetBrains Mono"/);
});
