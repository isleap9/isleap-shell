import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const S = loadQmlLibrary(path.join(dir, "SessionSignals.js"), ["parseLine"]);

test("parseLine recognises login1 signals", () => {
    assert.deepEqual(S.parseLine("/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (true,)"), { kind: "sleep", sleeping: true });
    assert.deepEqual(S.parseLine("/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (false,)"), { kind: "sleep", sleeping: false });
    assert.deepEqual(S.parseLine("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Lock ()"), { kind: "lock" });
    assert.deepEqual(S.parseLine("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Unlock ()"), { kind: "unlock" });
    assert.equal(S.parseLine("/org/freedesktop/login1: org.freedesktop.login1.Manager.SessionNew (\"x\", o \"/org/x\")"), null);
    assert.equal(S.parseLine(""), null);
});
