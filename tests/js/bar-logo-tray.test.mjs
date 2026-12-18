import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("logo module is wired into the bar and settings", () => {
    const bar = read("quickshell/modules/frame/Bar.qml");
    const osIcon = read("quickshell/modules/frame/bar/OsIcon.qml");
    const page = read("quickshell/modules/settings/pages/BarPage.qml");
    const modulesCard = read("quickshell/modules/settings/pages/bar/BarModulesCard.qml");
    assert.match(bar, /"logo"/);
    assert.match(bar, /logoComp/);
    assert.match(osIcon, /screenCfg\.general\.logo/);
    assert.match(osIcon, /ArchIcon/);
    assert.match(page, /BarModulesCard\s*\{/);
    assert.match(modulesCard, /knownModules[\s\S]*"logo"/);
    assert.match(modulesCard, /logo:\s*\{\s*label:/);
    assert.match(modulesCard, /cfg\.bar\.modules\s*=/);
});

test("tray filters hidden/passive icons and exposes popout signals", () => {
    const tray = read("quickshell/modules/frame/bar/Tray.qml");
    const bar = read("quickshell/modules/frame/Bar.qml");
    assert.match(tray, /filterTrayEntries/);
    assert.match(tray, /resolveTrayIcon/);
    assert.ok(!tray.includes("trayPopoutHovered"));
    assert.match(tray, /signal trayPopoutRequested/);
    assert.match(tray, /anchorRoot/);
    assert.ok(!tray.includes("TrayMenu"));
    assert.ok(!bar.includes("hoverTrayEnter"));
    assert.match(bar, /togglePinnedTray/);
});
