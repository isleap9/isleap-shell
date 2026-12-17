import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("audio popout is implemented and registered", () => {
    const popout = read("quickshell/modules/popouts/AudioPopout.qml");
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(popout, /Audio\.sinks/);
    assert.match(popout, /Audio\.sources/);
    assert.match(popout, /Audio\.setVolume/);
    assert.match(popout, /Open settings/);
    assert.match(host, /AudioPopout/);
    assert.match(host, /case "audio"/);
});

test("active window popout and window info are implemented and registered", () => {
    const popout = read("quickshell/modules/popouts/ActiveWindowPopout.qml");
    const winfo = read("quickshell/modules/popouts/windowinfo/WindowInfo.qml");
    const preview = read("quickshell/modules/popouts/windowinfo/WindowPreview.qml");
    const details = read("quickshell/modules/popouts/windowinfo/WindowDetails.qml");
    const actions = read("quickshell/modules/popouts/windowinfo/WindowActions.qml");
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(popout, /ScreencopyView/);
    assert.match(popout, /Popouts\.detach\("winfo"\)/);
    assert.match(winfo, /WindowPreview/);
    assert.match(winfo, /WindowDetails/);
    assert.match(winfo, /WindowActions/);
    assert.match(preview, /ScreencopyView/);
    assert.match(details, /Fullscreen state/);
    assert.match(actions, /moveWindowToWorkspace/);
    assert.match(host, /ActiveWindowPopout/);
    assert.match(host, /case "activewindow"/);
    assert.match(host, /WindowInfo/);
});
