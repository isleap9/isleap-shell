import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

const sidebarDir = "quickshell/modules/drawers/sidebar";

test("Sidebar.qml orchestrates grouped notifications, empty state and clear-all sweep", () => {
    const src = read(`${sidebarDir}/Sidebar.qml`);
    for (const mod of ["qs.services", "qs.config", "qs.components"])
        assert.match(src, new RegExp(`import\\s+${mod.replace(".", "\\.")}\\b`), mod);
    assert.match(src, /property\s+bool\s+active:\s*false/);
    assert.match(src, /NotifGrouping\.groupByApp\(\s*Notifs\.entries\s*\)/);
    assert.match(src, /Notifs\.count/);
    assert.match(src, /Behavior on opacity/);
    assert.match(src, /Anim\s*\{/);
    for (const label of ['"Notifications"', '"notifications"'])
        assert.ok(src.includes(label), `missing label ${label}`);
    assert.match(src, /Colors\.outline\b/);
    assert.match(src, /SidebarEmpty\s*\{[\s\S]*?visible:\s*root\.count\s*===\s*0/);
    assert.match(src, /\bListView\s*\{/);
    assert.match(src, /clip:\s*true/);
    assert.match(src, /spacing:\s*8\b/);
    assert.match(src, /model:\s*root\.groups\b/);
    assert.match(src, /NotifGroupCard\s*\{[\s\S]*?appName:\s*modelData\.app\b/);
    assert.match(src, /ScrollBar\s*\{[\s\S]*?flickable:\s*list\b/);
    assert.match(src, /icon:\s*"clear_all"/);
    assert.match(src, /NotifGrouping\.clearTargets\(\s*Notifs\.entries\s*,\s*[^,]+,\s*30\s*\)/);
    assert.match(src, /Math\.max\(\s*15\s*,\s*Math\.min\(\s*80\s*,\s*70\s*-\s*12\s*\*\s*Math\.log\(\s*Math\.max\(\s*1\s*,\s*root\.count\s*\)\s*\)\s*\)\s*\)/);
    assert.match(src, /\bTimer\s*\{[\s\S]*?id:\s*clearTimer[\s\S]*?interval:/);
    assert.match(src, /root\.active/);
});

test("SidebarEmpty.qml resolves noNotifsPic with image fallback and message", () => {
    const src = read(`${sidebarDir}/SidebarEmpty.qml`);
    assert.match(src, /screenCfg\.paths\.noNotifsPic/);
    assert.match(src, /Quickshell\.env\(\s*"HOME"\s*\)/);
    assert.ok(src.includes("~/"), "missing tilde path handling");
    assert.ok(src.includes("file://"), "missing file:// handling");
    assert.match(src, /\bImage\s*\{/);
    assert.match(src, /Image\.Ready/);
    assert.match(src, /status\s*!==\s*Image\.Ready|status\s*===\s*Image\.Ready/);
    assert.match(src, /MaterialIcon\s*\{/);
    assert.match(src, /"notifications_none"/);
    assert.ok(src.includes("All up to date!"), "missing empty-state text");
    assert.match(src, /import\s+qs\.components\b/);
    assert.match(src, /Colors\.outline/);
});

test("NotifGroupCard.qml groups by app, persists expansion and clears with gestures", () => {
    const src = read(`${sidebarDir}/NotifGroupCard.qml`);
    assert.match(src, /import\s+["'][^"']*NotifGrouping\.js["']\s+as\s+NotifGrouping/);
    assert.match(src, /required\s+property\s+string\s+appName\b/);
    assert.match(src, /NotifGrouping\.activeNotifs\(\s*Notifs\.entries\s*,\s*root\.appName\s*\)/);
    assert.match(src, /NotifGrouping\.groupUrgency\(\s*root\.notifs\s*\)/);
    assert.match(src, /NotifGrouping\.previewSlice\(\s*root\.notifs\s*,\s*root\.expanded\s*,\s*screenCfg\.notifications\.groupPreviewNum\s*\)/);
    assert.match(src, /screenCfg\.notifications\.expandThreshold/);
    assert.match(src, /screenCfg\.notifications\.clearThreshold/);
    assert.match(src, /SidebarState\.expandedNotifs/);
    assert.match(src, /filter\(\s*name\s*=>\s*name\s*!==\s*root\.appName\s*\)/);
    assert.match(src, /NotifGrouping\.clearTargets\(\s*Notifs\.entries\s*,\s*root\.appName\s*,\s*30\s*\)/);
    assert.match(src, /\bNotificationIcon\s*\{/);
    assert.match(src, /"expand_more"/);
    assert.match(src, /Behavior on rotation/);
    assert.match(src, /Behavior on implicitHeight/);
    assert.match(src, /Qt\.RightButton/);
    assert.match(src, /Qt\.MiddleButton/);
    assert.match(src, /Colors\.secondary_container\b/);
    assert.match(src, /Colors\.surface_container_high\b/);
    assert.match(src, /screenTokens\.radii\.card/);
    assert.match(src, /NotifRow\s*\{/);
    assert.match(src, /entry:\s*modelData\b/);
    assert.match(src, /detailed:\s*root\.expanded\b/);
    assert.match(src, /Anim\s*\{/);
    assert.match(src, /Component\.onDestruction/);
});

test("NotifRow.qml locks entries and renders collapsed/expanded markdown bodies with actions", () => {
    const src = read(`${sidebarDir}/NotifRow.qml`);
    assert.match(src, /required\s+property\s+var\s+entry\b/);
    assert.match(src, /property\s+bool\s+detailed:\s*false/);
    assert.match(src, /Component\.onCompleted/);
    assert.match(src, /Component\.onDestruction/);
    assert.match(src, /typeof\s+root\.entry\.lock\s*===\s*"function"/);
    assert.match(src, /root\.entry\.lock\(\s*root\s*\)/);
    assert.match(src, /root\.entry\.unlock\(\s*root\s*\)/);
    assert.match(src, /elide:\s*Text\.ElideRight/);
    assert.match(src, /maximumLineCount:\s*1/);
    assert.match(src, /wrapMode:\s*Text\.Wrap/);
    assert.match(src, /Text\.MarkdownText/);
    assert.match(src, /Text\.PlainText/);
    assert.ok(src.includes("/[<*_`#\\[\\]]/"), "missing markdown heuristic regex");
    assert.match(src, /onLinkActivated/);
    assert.match(src, /Qt\.openUrlExternally/);
    assert.match(src, /Drawers\.close\(\)/);
    assert.match(src, /timeStr/);
    assert.match(src, /NotifActionRow\s*\{[\s\S]*?entry:\s*root\.entry/);
    assert.match(src, /Qt\.MiddleButton/);
    assert.match(src, /\.close\(\)/);
});

test("NotifActionRow.qml filters actions and wires close, invoke and copy buttons", () => {
    const src = read(`${sidebarDir}/NotifActionRow.qml`);
    assert.match(src, /required\s+property\s+var\s+entry\b/);
    // Restored entries have no live notification: app actions are hidden while
    // the unconditional close/copy pills remain available.
    assert.match(src, /if\s*\(\s*!root\.entry\s*\|\|\s*!root\.entry\.notification\s*\)[\s\S]*?return\s*\[\]\s*;/);
    assert.match(src, /identifier\s*!==\s*"default"/);
    assert.match(src, /\.invokeAction\s*\(/);
    assert.match(src, /\.close\s*\(\)/);
    assert.match(src, /"close"/);
    assert.match(src, /Quickshell\.clipboardText\s*=\s*[^;\n]*\.body/);
    assert.match(src, /"content_copy"/);
    assert.match(src, /copyTimer/);
    assert.match(src, /interval:\s*3000/);
    assert.match(src, /\bStateLayer\s*\{/);
    assert.match(src, /\bMouseArea\s*\{/);
    assert.match(src, /\bRepeater\s*\{/);
    assert.match(src, /Colors\.surface_container_highest\b/);
    assert.match(src, /Colors\.on_surface_variant\b/);
});

test("sidebar components stay within 300 lines and avoid slice-4-only modules", () => {
    const files = ["Sidebar.qml", "SidebarEmpty.qml", "NotifGroupCard.qml", "NotifRow.qml", "NotifActionRow.qml"]
        .map(name => `${sidebarDir}/${name}`);
    for (const file of files) {
        const src = read(file);
        assert.ok(src.trimEnd().split("\n").length <= 300, `${file} exceeds 300 lines`);
        assert.doesNotMatch(src, /NotifRules/);
        assert.doesNotMatch(src, /openHover/);
    }
});
