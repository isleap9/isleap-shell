import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

const utilitiesDir = "quickshell/modules/drawers/utilities";

function blockAfter(src, marker) {
    const start = src.indexOf(marker);
    assert.notEqual(start, -1, `${marker} missing`);
    const open = src.indexOf("{", start);
    assert.notEqual(open, -1, `opening brace for ${marker} missing`);
    let depth = 0;
    for (let i = open; i < src.length; i++) {
        if (src[i] === "{") {
            depth++;
        } else if (src[i] === "}") {
            depth--;
            if (depth === 0)
                return src.slice(start, i + 1);
        }
    }
    throw new Error(`unterminated block ${marker}`);
}

test("Utilities.qml stacks the configured utility cards", () => {
    const src = read(`${utilitiesDir}/Utilities.qml`);
    assert.match(src, /property\s+bool\s+active:\s*false/);
    assert.match(src, /implicitWidth:\s*406\b/);
    assert.match(src, /spacing:\s*12\b/);
    for (const card of ["KeepAwakeCard", "RecorderCard", "QuickTogglesCard"])
        assert.match(src, new RegExp(`\\b${card}\\s*\\{`), card);
    assert.match(src, /Layout\.fillWidth:\s*true/);
    for (const key of ["keepAwake", "recorder", "quickToggles"])
        assert.match(src, new RegExp(`screenCfg\\.utilities\\.cards\\.${key}\\b`), key);
    assert.match(src, /RecorderCard\s*\{[\s\S]*?active:\s*root\.active/);
    assert.match(src, /"No utility cards enabled"/);
});

test("KeepAwakeCard wires the idle inhibitor and the active-since chip", () => {
    const src = read(`${utilitiesDir}/KeepAwakeCard.qml`);
    assert.match(src, /import\s+qs\.daemons\b/);
    assert.match(src, /import\s+["'][^"']*UtilitiesHelpers\.js["']\s+as\s+UtilitiesHelpers/);
    assert.match(src, /M3Switch\s*\{[\s\S]*?checked:\s*IdleInhibit\.inhibitIdle/);
    assert.match(src, /onToggled:\s*checked\s*=>\s*IdleInhibit\.inhibitIdle\s*=\s*checked/);
    assert.match(src, /icon:\s*"coffee"/);
    for (const text of ["Keep awake", "Preventing sleep mode", "Normal power management"])
        assert.ok(src.includes(`"${text}"`), `missing text ${text}`);
    assert.match(src, /UtilitiesHelpers\.formatActiveSince\(\s*IdleInhibit\.inhibitingSince\s*,\s*Units\.twelveHourClock\s*\)/);
    assert.match(src, /Colors\.secondary\b/);
    assert.match(src, /Colors\.on_secondary\b/);
    assert.match(src, /Colors\.secondary_container\b/);
    assert.match(src, /Colors\.on_secondary_container\b/);
    assert.match(src, /Colors\.primary\b/);
    assert.match(src, /Colors\.on_primary\b/);
    // The chip expands with an animated reveal driving both height and opacity.
    assert.match(src, /property\s+real\s+chipReveal:/);
    assert.match(src, /Behavior on chipReveal\s*\{\s*Anim\s*\{/);
    assert.match(src, /opacity:\s*root\.chipReveal/);
    assert.match(src, /Layout\.preferredHeight:\s*[^;\n]*chipReveal/);
});

test("RecorderCard drives Recorder state, modes and controls", () => {
    const src = read(`${utilitiesDir}/RecorderCard.qml`);
    assert.match(src, /import\s+["'][^"']*RecorderFormat\.js["']\s+as\s+RecorderFormat/);
    for (const ref of [
        "Recorder.running", "Recorder.paused", "Recorder.elapsed",
        "Recorder.start", "Recorder.stop", "Recorder.togglePause"
    ])
        assert.ok(src.includes(ref), `missing ${ref}`);
    assert.match(src, /property\s+bool\s+active:\s*false/);
    assert.match(src, /property\s+string\s+mode:\s*"fullscreen"/);
    assert.match(src, /property\s+bool\s+menuOpen:\s*false/);
    for (const id of ["fullscreen", "region", "fullscreen-sound", "region-sound"])
        assert.ok(src.includes(`"${id}"`), `missing mode id ${id}`);
    assert.match(src, /RecorderFormat\.recordModeArgs\s*\(/);
    assert.match(src, /Recorder\.start\(\s*RecorderFormat\.recordModeArgs\(/);
    assert.match(src, /RecorderFormat\.formatElapsed\(\s*Recorder\.elapsed\s*\)/);
    assert.match(src, /Recorder\.paused\s*\?\s*"Paused"\s*:\s*Recorder\.running\s*\?\s*"Running\.\.\."\s*:\s*"Ready"/);
    for (const label of [
        "Screen recorder", "Ready", "Running...", "Paused", "Recording for",
        "REC", "PAUSED", "Fullscreen", "Region", "Fullscreen with sound", "Region with sound"
    ])
        assert.ok(src.includes(label), `missing label ${label}`);
    assert.match(src, /enabled:\s*!Recorder\.running/);
    assert.match(src, /RecordingsList\s*\{[\s\S]*?id:\s*list[\s\S]*?active:\s*root\.active/);
    assert.match(src, /SequentialAnimation/);
    assert.match(src, /Colors\.error\b/);
    assert.match(src, /Colors\.tertiary\b/);
    assert.match(src, /Connections\s*\{[\s\S]*?target:\s*Recorder[\s\S]*?function\s+onRunningChanged/);
    assert.match(src, /list\.refresh\(\)/);
});

test("RecordingsList scans, plays, opens and deletes recordings inline", () => {
    const src = read(`${utilitiesDir}/RecordingsList.qml`);
    assert.match(src, /import\s+["'][^"']*RecorderFormat\.js["']\s+as\s+RecorderFormat/);
    assert.match(src, /property\s+bool\s+active:\s*false/);
    assert.match(src, /property\s+bool\s+expanded:\s*false/);
    assert.match(src, /property\s+string\s+pendingDelete:\s*""/);
    assert.match(src, /property\s+var\s+recordings:\s*\[\]/);
    assert.match(src, /Quickshell\.env\(\s*"HOME"\s*\)\s*\+\s*"\/Videos\/Recordings"/);
    assert.match(src, /screenCfg\.general\.apps\.playback/);
    assert.match(src, /screenCfg\.general\.apps\.explorer/);
    assert.match(src, /recording_\*\.mp4/);
    assert.match(src, /"find"[\s\S]*?"-printf"/);
    assert.match(src, /RecorderFormat\.sortRecordingNames\(/);
    assert.match(src, /RecorderFormat\.formatRecordingLabel\(/);
    assert.match(src, /Units\.twelveHourClock/);
    assert.match(src, /Quickshell\.execDetached\(\[\.\.\.\(screenCfg\.general\.apps\.playback \|\| \[\]\),/);
    assert.match(src, /Quickshell\.execDetached\(\[\.\.\.\(screenCfg\.general\.apps\.explorer \|\| \[\]\),/);
    assert.match(src, /command:\s*\["rm",\s*"-f",\s*"--"/);
    assert.match(src, /interval:\s*4000/);
    assert.match(src, /"Cancel"/);
    assert.match(src, /"Delete"/);
    assert.match(src, /"Recordings"/);
    assert.match(src, /"No recordings found"/);
    assert.match(src, /onActiveChanged/);
    assert.match(src, /Connections\s*\{[\s\S]*?target:\s*Recorder[\s\S]*?function\s+onRunningChanged/);
    assert.match(src, /expanded\s*\?\s*10\s*:\s*3/);
    assert.match(src, /ScrollBar\s*\{/);
    assert.match(src, /clip:\s*true/);
});

test("QuickTogglesCard filters toggles and maps every id to its service", () => {
    const src = read(`${utilitiesDir}/QuickTogglesCard.qml`);
    assert.match(src, /import\s+["'][^"']*UtilitiesHelpers\.js["']\s*as\s+UtilitiesHelpers/);
    assert.match(src, /UtilitiesHelpers\.visibleQuickToggles\(\s*screenCfg\.utilities\.quickToggles\s*,\s*Vpn\.selectedProvider\.length\s*>\s*0\s*\)/);
    assert.match(src, /"Quick toggles"/);
    assert.match(src, /splitIndex:\s*Math\.ceil\([\s\S]*?\/\s*2\s*\)/);
    assert.match(src, /needExtraRow:\s*[\s\S]*?>\s*6/);
    assert.match(src, /slice\(\s*0\s*,\s*root\.splitIndex\s*\)/);
    assert.match(src, /slice\(\s*root\.splitIndex\s*\)/);
    for (const id of ["wifi", "bluetooth", "mic", "settings", "gameMode", "wallpaperPlaying", "dnd", "vpn"])
        assert.ok(src.includes(`"${id}"`), `missing id ${id}`);
    const checks = [
        [/case\s+"wifi":\s*return\s+Nmcli\.wifiEnabled/, "wifi checked"],
        [/Nmcli\.toggleWifi\(\)/, "wifi toggle"],
        [/case\s+"bluetooth":\s*return\s+Bluetooth\.enabled/, "bluetooth checked"],
        [/case\s+"bluetooth":\s*return\s+Bluetooth\.available/, "bluetooth interactive"],
        [/Bluetooth\.toggle\(\)/, "bluetooth toggle"],
        [/Audio\.sourceAvailable\s*&&\s*!Audio\.sourceMuted/, "mic checked"],
        [/Audio\.source\.audio\.muted\s*=\s*!Audio\.sourceMuted/, "mic toggle"],
        [/Drawers\.close\(\)/, "close drawer"],
        [/Settings\.show\(\)/, "settings"],
        [/case\s+"gameMode":\s*return\s+GameMode\.enabled/, "gameMode checked"],
        [/case\s+"gameMode":\s*return\s+GameMode\.available/, "gameMode interactive"],
        [/GameMode\.toggle\(\)/, "gameMode toggle"],
        [/case\s+"wallpaperPlaying":\s*return\s+WallpaperPlayback\.playing/, "wallpaperPlaying checked"],
        [/WallpaperPlayback\.playing\s*=\s*!WallpaperPlayback\.playing/, "wallpaperPlaying toggle"],
        [/case\s+"dnd":\s*return\s+screenCfg\.notifications\.doNotDisturb/, "dnd checked"],
        [/Notifs\.toggleDoNotDisturb\(\)/, "dnd toggle"],
        [/Vpn\.connected\s*&&\s*Vpn\.status\.state\s*!==\s*"needs-auth"\s*&&\s*Vpn\.status\.state\s*!==\s*"error"/, "vpn checked"],
        [/case\s+"vpn":\s*return\s+!Vpn\.connecting\s*&&\s*!Vpn\.disconnecting/, "vpn interactive"],
        [/Vpn\.toggle\(\)/, "vpn toggle"]
    ];
    for (const [re, label] of checks)
        assert.match(src, re, label);
    assert.match(src, /isToggle:\s*[^,\n]*"settings"/);
    assert.match(src, /QuickToggleButton\s*\{/);
});

test("QuickToggleButton morphs on hover and presses down", () => {
    const src = read(`${utilitiesDir}/QuickToggleButton.qml`);
    for (const prop of ["icon", "checked", "interactive", "isToggle"])
        assert.match(src, new RegExp(`property\\s+(?:string|bool)\\s+${prop}\\b`), prop);
    assert.match(src, /signal\s+clicked/);
    assert.match(src, /screenTokens\.radii\.iconHover/);
    assert.match(src, /Behavior on radius\s*\{\s*Anim\s*\{/);
    assert.match(src, /scale:\s*[^:\n]*pressed\s*\?\s*0\.9\d*\s*:\s*1/);
    assert.match(src, /Colors\.primary_container\b/);
    assert.match(src, /Colors\.on_primary_container\b/);
    assert.match(src, /Colors\.surface_container_highest\b/);
    assert.match(src, /Colors\.on_surface_variant\b/);
    assert.match(src, /StateLayer\s*\{/);
    assert.match(src, /MouseArea\s*\{/);
});

test("StatusToastCard maps toast types to tonal containers and controls lifecycle", () => {
    const src = read("quickshell/modules/drawers/StatusToastCard.qml");
    assert.match(src, /required\s+property\s+var\s+entry/);
    for (const field of ["title", "message", "icon", "type"])
        assert.match(src, new RegExp(`entry\\.${field}\\b`), field);
    assert.match(src, /entry\.close\s*\(\)/);
    assert.match(src, /entry\.lock\s*\(\s*root\s*\)/);
    assert.match(src, /entry\.unlock\s*\(\s*root\s*\)/);
    assert.match(src, /typeof\s+[^;\n]*\.lock\s*===\s*"function"/);
    assert.match(src, /typeof\s+[^;\n]*\.unlock\s*===\s*"function"/);

    const container = blockAfter(src, "containerColor:");
    assert.match(container, /case\s+"success":\s*return\s+Colors\.tertiary_container/);
    assert.match(container, /case\s+"warning":\s*return\s+Colors\.secondary_container/);
    assert.match(container, /case\s+"error":\s*return\s+Colors\.error_container/);
    assert.match(container, /Colors\.surface_container_high/);

    const content = blockAfter(src, "contentColor:");
    assert.match(content, /case\s+"success":\s*return\s+Colors\.on_tertiary_container/);
    assert.match(content, /case\s+"warning":\s*return\s+Colors\.on_secondary_container/);
    assert.match(content, /case\s+"error":\s*return\s+Colors\.on_error_container/);
    assert.match(content, /Colors\.on_surface\b/);

    const message = blockAfter(src, "messageColor:");
    assert.match(message, /Colors\.on_surface_variant\b/);

    const border = blockAfter(src, "borderColor:");
    assert.match(border, /Qt\.alpha\(\s*Colors\.tertiary\s*,\s*0\.3\s*\)/);
    assert.match(border, /Qt\.alpha\(\s*Colors\.secondary\s*,\s*0\.3\s*\)/);
    assert.match(border, /Qt\.alpha\(\s*Colors\.error\s*,\s*0\.3\s*\)/);
    assert.match(border, /Colors\.outline_variant\b/);

    assert.match(src, /border\.width:\s*1/);
    assert.match(src, /radius:\s*screenTokens\.radii\.medium/);
    assert.match(src, /40/);
    assert.match(src, /elide:/);
    assert.match(src, /textFormat:\s*Text\.PlainText/);
    assert.match(src, /HoverHandler\s*\{/);
    assert.match(src, /StateLayer\s*\{/);
    assert.match(src, /MouseArea\s*\{/);
    assert.match(src, /Component\.onDestruction/);
    assert.match(src, /"check_circle"/);
    assert.match(src, /"warning"/);
    assert.match(src, /"error"/);
    assert.match(src, /"info"/);
});

test("StatusToasts filters fullscreen, limits and positions the stack with mask aliases", () => {
    const src = read("quickshell/modules/drawers/StatusToasts.qml");
    assert.match(src, /import\s+["'][^"']*NotifGrouping\.js["']\s*as\s+NotifGrouping/);
    assert.match(src, /import\s+["'][^"']*UtilitiesHelpers\.js["']\s*as\s+UtilitiesHelpers/);
    for (const prop of ["cutoutLeft", "cutoutTop", "cutoutRight", "cutoutBottom"])
        assert.match(src, new RegExp(`property\\s+(?:real|double|int)\\s+${prop}\\b`), prop);
    assert.match(src, /property\s+bool\s+screenFocused:\s*true/);
    assert.match(src, /property\s+(?:real|double)\s+bottomLift:\s*0/);
    assert.match(src, /Hypr\.hasFullscreenWindow\(\s*Hypr\.focusedMonitor\s*\)/);
    assert.match(src, /NotifGrouping\.shouldShowToasterToast\(\s*\{[\s\S]*?type:[\s\S]*?fullscreenActive:\s*root\.fullscreenActive[\s\S]*?mode:\s*screenCfg\.utilities\.toasts\.fullscreen/);
    assert.match(src, /UtilitiesHelpers\.limitToasts\([\s\S]*?screenCfg\.utilities\.maxToasts\s*\)/);
    assert.match(src, /panelWidth:\s*Math\.min\(\s*406\s*,\s*Math\.max\(\s*0\s*,\s*root\.cutoutRight\s*-\s*root\.cutoutLeft\s*-\s*24\s*\)\s*\)/);
    assert.match(src, /bottomY:\s*root\.cutoutBottom\s*-\s*12\s*-\s*Math\.max\(\s*0\s*,\s*root\.bottomLift\s*\)/);
    assert.match(src, /verticalLayoutDirection:\s*ListView\.BottomToTop/);
    assert.match(src, /interactive:\s*false/);
    assert.match(src, /clip:\s*false/);
    assert.match(src, /spacing:\s*8\b/);
    assert.match(src, /StatusToastCard\s*\{/);
    assert.match(src, /entry:\s*modelData/);
    assert.match(src, /width:\s*list\.width/);
    assert.match(src, /x:\s*root\.cutoutRight\s*-\s*12\s*-\s*root\.panelWidth/);
    assert.match(src, /y:\s*root\.bottomY\s*-\s*height/);
    assert.match(src, /Math\.min\(\s*Math\.max\(\s*0\s*,\s*root\.bottomY\s*-\s*root\.cutoutTop\s*\)\s*,\s*list\.contentHeight\s*\)/);
    assert.match(src, /visible:\s*root\.screenFocused\s*&&\s*root\.visibleEntries\.length\s*>\s*0/);
    assert.match(src, /showing:\s*root\.screenFocused\s*&&\s*root\.visibleEntries\.length\s*>\s*0/);
    assert.match(src, /maskX:\s*root\.showing\s*\?\s*list\.x\s*:\s*0/);
    assert.match(src, /maskY:\s*root\.showing\s*\?\s*list\.y\s*:\s*0/);
    assert.match(src, /maskWidth:\s*root\.showing\s*\?\s*list\.width\s*:\s*0/);
    assert.match(src, /maskHeight:\s*root\.showing\s*\?\s*list\.height\s*:\s*0/);
    assert.match(src, /add:\s*Transition/);
    assert.match(src, /move:\s*Transition/);
    assert.match(src, /Anim\s*\{/);
    assert.match(src, /Colors\./);
});

test("new utilities and status toast components stay within the 300-line budget", () => {
    const files = [
        `${utilitiesDir}/Utilities.qml`,
        `${utilitiesDir}/KeepAwakeCard.qml`,
        `${utilitiesDir}/RecorderCard.qml`,
        `${utilitiesDir}/RecordingsList.qml`,
        `${utilitiesDir}/QuickTogglesCard.qml`,
        `${utilitiesDir}/QuickToggleButton.qml`,
        "quickshell/modules/drawers/StatusToasts.qml",
        "quickshell/modules/drawers/StatusToastCard.qml"
    ];
    for (const file of files) {
        const lines = read(file).trimEnd().split("\n").length;
        assert.ok(lines <= 300, `${file}: ${lines} lines`);
    }
});
