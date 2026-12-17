import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("shell.qml instantiates the background overlay per screen", () => {
    const shell = read("quickshell/shell.qml");
    assert.match(shell, /import\s+qs\.modules\.background/);
    assert.match(shell, /Variants\s*\{\s*model:\s*Quickshell\.screens\s*Background\s*\{\s*\}\s*\}/);
});

test("Background is a click-through bottom layer window gated by config", () => {
    const bg = read("quickshell/modules/background/Background.qml");
    assert.match(bg, /WlrLayershell\.layer:\s*WlrLayer\.Bottom/);
    assert.match(bg, /WlrLayershell\.namespace:\s*"isleap-background"/);
    assert.match(bg, /exclusionMode:\s*ExclusionMode\.Ignore/);
    assert.match(bg, /mask:\s*Region\s*\{\s*\}/);
    assert.match(bg, /color:\s*"transparent"/);
    assert.match(bg, /visible:\s*screenCfg\.background\.enabled\s*&&\s*\(\s*screenCfg\.background\.desktopClock\.enabled\s*\|\|\s*screenCfg\.background\.visualiser\.enabled\s*\)/s);
    assert.match(bg, /BackgroundLayout\.cutoutGeometry/);
});

test("DesktopClock consumes its config, layout helpers, time and twelve-hour units", () => {
    const clock = read("quickshell/modules/background/DesktopClock.qml");
    for (const key of [
        "enabled", "scale", "position", "invertColors",
        "background.enabled", "background.opacity",
        "shadow.enabled", "shadow.opacity", "shadow.blur"
    ])
        assert.match(clock, new RegExp(`screenCfg\\.background\\.desktopClock\\.${key.replace(".", "\\.")}\\b`), key);
    assert.match(clock, /BackgroundLayout\.clockAnchor/);
    assert.match(clock, /BackgroundLayout\.clockUseContainerColors/);
    assert.match(clock, /\bTime\./);
    assert.match(clock, /Units\.twelveHourClock/);
    assert.match(clock, /Time\.hourStr/);
    assert.match(clock, /Time\.minuteStr/);
    assert.match(clock, /Time\.amPmStr/);
    assert.match(clock, /Time\.date/);
    assert.match(clock, /text:\s*":"/);
    assert.match(clock, /month:\s*"long"/);
    assert.match(clock, /getDate\(\)/);
    assert.match(clock, /weekday:\s*"long"/);
    assert.match(clock, /toUpperCase\(\)/);
});

test("Visualiser gates cava ownership on config, workspace and lifecycle", () => {
    const vis = read("quickshell/modules/background/Visualiser.qml");
    for (const key of ["enabled", "autoHide", "rounding", "spacing", "centerGap"])
        assert.match(vis, new RegExp(`screenCfg\\.background\\.visualiser\\.${key}\\b`), key);
    assert.match(vis, /BackgroundLayout\.visualiserShouldShow/);
    assert.match(vis, /Hypr\.monitorFor/);
    assert.match(vis, /readonly property string owner:\s*"background:"\s*\+\s*\(\s*root\.screen\s*\?\s*root\.screen\.name\s*:\s*""\s*\)/);
    assert.match(vis, /Audio\.cava\.acquire\(root\.owner\)/);
    assert.match(vis, /Audio\.cava\.release\(root\.owner\)/);
    assert.match(vis, /Component\.onCompleted/);
    assert.match(vis, /Component\.onDestruction/);
    assert.match(vis, /onShouldBeActiveChanged/);
    assert.match(vis, /Qt\.alpha\(\s*Colors\.primary\s*,\s*0\.7\s*\)/);
    assert.match(vis, /Qt\.alpha\(\s*Colors\.inverse_primary\s*,\s*0\.7\s*\)/);
});

test("VisualiserBars renders smoothed bars with VisualiserMath on a Canvas", () => {
    const bars = read("quickshell/modules/background/VisualiserBars.qml");
    assert.match(bars, /import\s+["'][^"']*VisualiserMath\.js["']\s+as\s+VisualiserMath/);
    assert.match(bars, /VisualiserMath\.barRects/);
    assert.match(bars, /VisualiserMath\.advance/);
    assert.match(bars, /\bCanvas\s*\{/);
    assert.match(bars, /\bFrameAnimation\s*\{/);
    assert.match(bars, /createLinearGradient/);
    for (const prop of ["values", "displayValues", "primaryColor", "secondaryColor", "rounding", "spacing", "centerGap", "animationDuration", "active"])
        assert.match(bars, new RegExp(`property\\s+\\w+\\s+${prop}\\b`), prop);
    assert.match(bars, /readonly property bool settled/);
    assert.match(bars, /function advance\(/);
});
