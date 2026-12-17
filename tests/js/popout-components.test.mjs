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
