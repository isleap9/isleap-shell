import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const files = [
    "quickshell/services/Lyrics.qml",
    "quickshell/services/Weather.qml",
    "quickshell/services/Nmcli.qml",
    "quickshell/services/NmcliSaved.qml",
    "quickshell/services/NmcliEthernet.qml",
    "quickshell/services/Keyboard.qml",
    "quickshell/services/Hypr.qml",
    "quickshell/services/Brightness.qml",
    "quickshell/services/Vpn.qml",
    "quickshell/modules/frame/bar/GapMarkers.qml",
    "quickshell/modules/frame/bar/SpecialWorkspaces.qml",
    "quickshell/modules/frame/bar/Workspaces.qml",
    "quickshell/modules/frame/bar/workspaces/WorkspaceCell.qml"
];

test("foundation service files stay within the ~300-line guideline", () => {
    for (const file of files) {
        const content = fs.readFileSync(path.join(root, file), "utf8");
        const lines = content.endsWith("\n") ? content.slice(0, -1).split("\n").length : content.split("\n").length;
        assert.ok(lines <= 300, `${file}: ${lines} lines`);
    }
});
