import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("Drawers state tracks sidebar, utilities and per-surface enabled guards", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    assert.match(drawers, /readonly property var names:\s*\["launcher", "dashboard", "controlcenter", "power", "sidebar", "utilities"\]/);
    assert.match(drawers, /readonly property real sidebarWidth:\s*430/);
    assert.match(drawers, /readonly property real utilitiesWidth:\s*430/);
    assert.match(drawers, /property real sidebarProgress:/);
    assert.match(drawers, /property real utilitiesProgress:/);
    assert.match(drawers, /readonly property bool sidebarOpen:/);
    assert.match(drawers, /readonly property bool utilitiesOpen:/);
    assert.match(drawers, /Behavior on sidebarProgress/);
    assert.match(drawers, /Behavior on utilitiesProgress/);
    assert.match(drawers, /cfg\.sidebar\.enabled/);
    assert.match(drawers, /cfg\.utilities\.enabled/);
    assert.match(drawers, /onSidebarEnabledHereChanged/);
    assert.match(drawers, /onUtilitiesEnabledHereChanged/);
    const core = read("scripts/isleap_lib/core.py");
    const drawersBlock = core.slice(core.indexOf("DRAWERS = ["), core.indexOf("]", core.indexOf("DRAWERS = [")));
    for (const name of ["launcher", "dashboard", "controlcenter", "power", "sidebar", "utilities"])
        assert.ok(drawersBlock.includes(`"${name}"`), name);
});

test("UtilitiesDrawer renders the corner surface, flares, hover and mask", () => {
    const src = read("quickshell/modules/drawers/UtilitiesDrawer.qml");
    for (const imp of ["qs.components", "qs.config", "qs.services", "qs.modules.drawers.utilities"])
        assert.ok(src.includes(imp), imp);
    assert.match(src, /Drawers\.utilitiesWidth/);
    assert.match(src, /Config\.forScreen\(/);
    assert.match(src, /Appearance\.forScreen\(/);
    assert.match(src, /Shape\s*\{/);
    assert.match(src, /Flare\s*\{[\s\S]*?Flare\s*\{/);
    assert.match(src, /HoverHandler\s*\{/);
    assert.match(src, /property bool active: false/);
    assert.match(src, /clip:\s*true/);
    assert.match(src, /cutoutBottom/);
    assert.match(src, /cutoutRight/);
    assert.match(src, /contentHovered:/);
    assert.match(src, /maskX:/);
    assert.match(src, /maskY:/);
    assert.match(src, /maskWidth:/);
    assert.match(src, /maskHeight:/);
});

test("DrawerOverlays and Frame wire utilities, sidebar, status toasts and bottom lift", () => {
    const host = read("quickshell/modules/drawers/DrawerHost.qml");
    const overlays = read("quickshell/modules/drawers/DrawerOverlays.qml");
    const frame = read("quickshell/modules/frame/Frame.qml");
    const sensors = read("quickshell/modules/drawers/DrawerEdgeSensors.qml");
    for (const name of ["UtilitiesDrawer", "SidebarDrawer", "SidebarUtilitiesSensors", "StatusToasts", "Toasts"])
        assert.ok(overlays.includes(name), name);
    assert.match(overlays, /StatusToasts\s*\{/);
    assert.match(overlays, /bottomLift:/);
    assert.match(overlays, /Drawers\.utilitiesProgress/);
    assert.match(overlays, /Drawers\.sidebarProgress/);
    assert.match(overlays, /utilitiesContentHovered:\s*utilitiesDrawer\.contentHovered/);
    assert.match(overlays, /sidebarContentHovered:\s*sidebarDrawer\.contentHovered/);
    for (const name of ["utilitiesMaskX", "utilitiesMaskY", "utilitiesMaskWidth", "utilitiesMaskHeight",
        "statusToastsMaskX", "statusToastsMaskY", "statusToastsMaskWidth", "statusToastsMaskHeight"])
        assert.ok(host.includes(name), name);
    assert.match(host, /sidebarInset:\s*Drawers\.sidebarWidth \* root\.sidebarProgress/);
    assert.match(host, /cutoutRight:\s*width - edgeRight - controlCenterInset - sidebarInset/);
    assert.match(frame, /Drawers\.sidebarWidth \* Drawers\.sidebarProgress/);
    assert.match(frame, /drawerHost\.utilitiesMaskX/);
    assert.match(frame, /drawerHost\.statusToastsMaskX/);
    assert.match(sensors, /Drawers\.utilitiesWidth/);
    assert.match(sensors, /launcherCornerWidth/);
    assert.match(sensors, /Math\.max\(0, root\.cutoutWidth - root\.launcherCornerWidth\)/);
    assert.match(frame, /Drawers\.openOn\("launcher", root\.modelData\.name\)/);
});

test("Toasts bottomLift keeps top positions intact and hides the bottom flare when lifted", () => {
    const src = read("quickshell/modules/drawers/Toasts.qml");
    assert.match(src, /property real bottomLift:\s*0/);
    assert.match(src, /readonly property real bottomEdge:/);
    assert.match(src, /readonly property real drawerY:.*bottomEdge - panelHeight/);
    assert.match(src, /readonly property real drawerBottom:.*bottomEdge/);
    assert.match(src, /readonly property bool flareAVisible:/);
    assert.match(src, /root\.bottomEdge - targetHeight - flareSize/);
    assert.match(src, /root\.bottomEdge - maskY/);
    assert.match(src, /root\.bottomEdge/);
    assert.match(src, /root\.flareAVisible/);
});

test("SidebarDrawer and SidebarUtilitiesSensors wire hover, timers and drag", () => {
    const drawer = read("quickshell/modules/drawers/SidebarDrawer.qml");
    const sensors = read("quickshell/modules/drawers/SidebarUtilitiesSensors.qml");
    assert.match(drawer, /import\s+qs\.modules\.drawers\.sidebar\b/);
    assert.match(drawer, /Drawers\.sidebarWidth/);
    assert.match(drawer, /contentPadding:\s*12/);
    assert.match(drawer, /StyledRect\s*\{[\s\S]*?radius:\s*root\.screenTokens\.radii\.card/);
    assert.match(drawer, /Sidebar\s*\{[\s\S]*?active:\s*root\.active/);
    assert.match(drawer, /contentHovered:/);
    assert.match(drawer, /HoverHandler\s*\{/);
    assert.match(drawer, /clip:\s*true/);

    assert.match(sensors, /utilitiesSensorEnabled:/);
    assert.match(sensors, /utilitiesHoverTimer/);
    assert.match(sensors, /Drawers\.openOn\("utilities",\s*root\.screenName\)/);
    assert.match(sensors, /interval:\s*200/);
    assert.match(sensors, /Drawers\.current === "utilities"/);
    assert.match(sensors, /sidebarHoverEnabled:/);
    assert.match(sensors, /sidebarDragEnabled:/);
    assert.match(sensors, /sidebar\.minHoverThreshold/);
    assert.match(sensors, /sidebarHoverTimer/);
    assert.match(sensors, /Drawers\.openOn\("sidebar",\s*root\.screenName\)/);
    assert.match(sensors, /sidebar\.dragThreshold/);
    assert.match(sensors, /Drawers\.close\(\)/);
    assert.match(sensors, /hoverDelayMs/);
});
