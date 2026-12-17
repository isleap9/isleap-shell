import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const tabs = fs.readFileSync(path.join(root, "quickshell/modules/drawers/dashboard/DashboardTabs.qml"), "utf8");

test("dashboard tab hover/click layer spans the full tab column", () => {
    const blocks = [...tabs.matchAll(/DashState\s*\{([\s\S]*?)\n\s*\}/g)];
    assert.equal(blocks.length, 1, "expected one DashState per tab delegate");
    const block = blocks[0][1];
    assert.match(block, /anchors\.left:\s*parent\.left/);
    assert.match(block, /anchors\.right:\s*parent\.right/);
    assert.match(block, /anchors\.verticalCenter:\s*parent\.verticalCenter/);
    assert.match(block, /height:\s*content\.implicitHeight\s*\+\s*10/);
    assert.ok(!block.includes("anchors.fill: parent"), "state layer must not shrink to the content box");
});

test("DashState is a direct child of the tab column, not of content", () => {
    assert.match(tabs, /^ {20}DashState \{/m, "DashState should be declared at tabColumn child indentation");
    const contentStart = tabs.indexOf("id: content");
    assert.ok(contentStart !== -1);
    const dashIndex = tabs.indexOf("DashState {");
    assert.ok(dashIndex < contentStart, "DashState should be declared before the content item so the tint stays behind the icon/label");
});
