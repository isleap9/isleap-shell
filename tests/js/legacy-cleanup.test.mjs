import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const qmlRoot = path.join(root, "quickshell");

function walk(dir, out = []) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(full, out);
        else if (entry.name.endsWith(".qml")) out.push(full);
    }
    return out;
}

test("legacy frame section popup and tray menu are removed", () => {
    for (const rel of [
        "quickshell/modules/drawers/SectionPopup.qml",
        "quickshell/modules/frame/bar/TrayMenu.qml",
        "quickshell/modules/frame/bar/TrayMenuRow.qml"
    ]) assert.equal(fs.existsSync(path.join(root, rel)), false, rel);
    const leftovers = walk(qmlRoot).filter(file => /SectionPopup|TrayMenuRow|TrayMenu\b|sectionMask|sectionProgress|lastSection/.test(fs.readFileSync(file, "utf8")));
    assert.deepEqual(leftovers.map(f => path.relative(root, f)), []);
});

test("Drawers state only tracks frame drawers", () => {
    const drawers = fs.readFileSync(path.join(qmlRoot, "services/Drawers.qml"), "utf8");
    assert.match(drawers, /readonly property var names: \["launcher", "dashboard", "controlcenter", "power", "sidebar", "utilities"\]/);
    assert.ok(!drawers.includes("sectionOpen"));
    assert.ok(!drawers.includes("lastSection"));
    const status = fs.readFileSync(path.join(qmlRoot, "modules/frame/bar/StatusCapsule.qml"), "utf8");
    assert.match(status, /signal popoutRequested/);
    assert.ok(!status.includes("popoutHovered"));
});

test("popouts open only on click, never on hover", () => {
    const status = fs.readFileSync(path.join(qmlRoot, "modules/frame/bar/StatusCapsule.qml"), "utf8");
    const active = fs.readFileSync(path.join(qmlRoot, "modules/frame/bar/ActiveWindow.qml"), "utf8");
    const tray = fs.readFileSync(path.join(qmlRoot, "modules/frame/bar/Tray.qml"), "utf8");
    const bar = fs.readFileSync(path.join(qmlRoot, "modules/frame/Bar.qml"), "utf8");
    const host = fs.readFileSync(path.join(qmlRoot, "modules/popouts/PopoutHost.qml"), "utf8");
    assert.ok(!status.includes("popoutHovered"));
    assert.ok(!active.includes("popoutHovered"));
    assert.ok(!tray.includes("trayPopoutHovered"));
    assert.ok(!bar.includes("Popouts.hoverEnter"));
    assert.ok(!bar.includes("Popouts.hoverTrayEnter"));
    assert.ok(!host.includes("Popouts.cardHovered"));
});
