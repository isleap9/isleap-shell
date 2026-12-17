import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const S = loadQmlLibrary(path.join(dir, "NotifStorage.js"), [
    "parsePersisted",
    "serializeEntries"
]);

const STRING_FIELDS = ["id", "summary", "body", "appIcon", "appName", "image", "desktopEntry"];
const BOOL_FIELDS = ["resident", "hasActionIcons"];
const PERSISTED_KEYS = [
    "time", "id", "summary", "body", "appIcon", "appName", "image",
    "expireTimeout", "urgency", "resident", "hasActionIcons",
    "desktopEntry", "actions"
];

test("parsePersisted rejects corrupt, non-array and empty input", () => {
    assert.deepEqual(Array.from(S.parsePersisted("{")), []);
    assert.deepEqual(Array.from(S.parsePersisted("{}")), []);
    assert.deepEqual(Array.from(S.parsePersisted("null")), []);
    assert.deepEqual(Array.from(S.parsePersisted("42")), []);
    assert.deepEqual(Array.from(S.parsePersisted(null)), []);
    assert.deepEqual(Array.from(S.parsePersisted(undefined)), []);
    assert.deepEqual(Array.from(S.parsePersisted("")), []);
    assert.deepEqual(Array.from(S.parsePersisted("[]")), []);
});

test("parsePersisted fills missing fields with defaults and skips non-objects", () => {
    const parsed = S.parsePersisted(JSON.stringify([{ id: 7 }, null, 5, "x"]));
    assert.equal(parsed.length, 1);
    const entry = parsed[0];
    assert.equal(entry.id, "7");
    for (const field of STRING_FIELDS) {
        if (field !== "id")
            assert.equal(entry[field], "");
    }
    assert.equal(typeof entry.time, "number");
    assert.ok(Number.isFinite(entry.time) && entry.time > 0);
    assert.equal(entry.expireTimeout, 0);
    assert.equal(entry.urgency, 1);
    for (const field of BOOL_FIELDS)
        assert.equal(entry[field], false);
    assert.deepEqual(Array.from(entry.actions), []);
    assert.deepEqual(Object.keys(entry).sort(), PERSISTED_KEYS.slice().sort());
});

test("parsePersisted sanitizes time, expireTimeout, urgency and booleans", () => {
    const parsed = S.parsePersisted(JSON.stringify([
        {
            time: 1700000000000, expireTimeout: "3000", urgency: 5,
            resident: 1, hasActionIcons: 0, summary: 12, appName: null
        },
        { time: 0, expireTimeout: -10, urgency: -2, resident: "yes", hasActionIcons: 1 },
        { time: "bad", expireTimeout: "bad", urgency: "bad" },
        { time: 1700000000001, expireTimeout: 0, urgency: 2.4 },
        { time: 1700000000002, urgency: 0 }
    ]));

    assert.equal(parsed[0].time, 1700000000000);
    assert.equal(parsed[0].expireTimeout, 3000);
    assert.equal(parsed[0].urgency, 2);
    assert.equal(parsed[0].resident, true);
    assert.equal(parsed[0].hasActionIcons, false);
    assert.equal(parsed[0].summary, "12");
    assert.equal(parsed[0].appName, "");

    assert.equal(parsed[1].expireTimeout, 0);
    assert.equal(parsed[1].urgency, 0);
    assert.equal(parsed[1].resident, true);
    assert.equal(parsed[1].hasActionIcons, true);

    assert.ok(Number.isFinite(parsed[2].time) && parsed[2].time > 0);
    assert.equal(parsed[2].expireTimeout, 0);
    assert.equal(parsed[2].urgency, 1);

    assert.equal(parsed[3].urgency, 2);
    assert.equal(parsed[4].urgency, 0);
    for (const entry of parsed) {
        assert.ok(Number.isInteger(entry.urgency));
        assert.ok(entry.urgency >= 0 && entry.urgency <= 2);
    }
});

test("parsePersisted filters actions from arrays and .values models", () => {
    const parsed = S.parsePersisted(JSON.stringify([
        {
            id: "a",
            actions: [
                null, 5, {}, { identifier: "", text: "" }, "x",
                { text: "Open" }, { identifier: "onlyId" },
                { identifier: "copy", text: "Copy", invoke: () => {} }
            ]
        },
        {
            id: "b",
            actions: {
                values: [
                    { identifier: "open", text: "Open" },
                    { identifier: "", text: "" },
                    null
                ]
            }
        },
        { id: "c", actions: { nope: true } }
    ]));

    assert.deepEqual(
        Array.from(parsed[0].actions, a => ({ identifier: a.identifier, text: a.text })),
        [
            { identifier: "", text: "Open" },
            { identifier: "onlyId", text: "" },
            { identifier: "copy", text: "Copy" }
        ]
    );
    assert.deepEqual(
        Array.from(parsed[1].actions, a => ({ identifier: a.identifier, text: a.text })),
        [{ identifier: "open", text: "Open" }]
    );
    assert.deepEqual(Array.from(parsed[2].actions), []);
});

test("parsePersisted caps entries at the first 200", () => {
    const entries = [];
    for (let i = 0; i < 250; i++)
        entries.push({ id: "e" + i, time: 1700000000000 + i });
    const parsed = S.parsePersisted(JSON.stringify(entries));
    assert.equal(parsed.length, 200);
    assert.equal(parsed[0].id, "e0");
    assert.equal(parsed[199].id, "e199");
});

test("serializeEntries skips closed entries, strips unknown keys and round-trips", () => {
    const entries = [
        {
            time: 1700000000000,
            id: "a",
            summary: "Hi",
            body: "There",
            appIcon: "icon",
            appName: "App",
            image: "/tmp/img.png",
            expireTimeout: 5000,
            urgency: 2,
            resident: true,
            hasActionIcons: false,
            desktopEntry: "app.desktop",
            actions: [{ identifier: "open", text: "Open", invoke: () => {} }],
            closed: false,
            extra: "drop me",
            notification: { foo: 1 }
        },
        { id: "closed", closed: true, summary: "Gone" },
        null,
        undefined,
        { id: "b", closed: false, summary: 42 }
    ];

    const out = S.serializeEntries(entries);
    assert.equal(typeof out, "string");
    const raw = JSON.parse(out);
    assert.deepEqual(raw.map(e => e.id), ["a", "b"]);
    assert.deepEqual(Object.keys(raw[0]).sort(), PERSISTED_KEYS.slice().sort());
    assert.equal("extra" in raw[0], false);
    assert.equal("notification" in raw[0], false);
    assert.equal("closed" in raw[0], false);
    assert.equal("invoke" in raw[0].actions[0], false);
    assert.deepEqual(raw[0].actions, [{ identifier: "open", text: "Open" }]);
    assert.equal(raw[1].summary, "42");

    const reparsed = S.parsePersisted(out);
    assert.deepEqual(Array.from(reparsed), raw);
});

test("serializeEntries returns [] for non-arrays and keeps open entries", () => {
    assert.equal(S.serializeEntries(null), "[]");
    assert.equal(S.serializeEntries(undefined), "[]");
    assert.equal(S.serializeEntries({}), "[]");
    assert.equal(S.serializeEntries("nope"), "[]");
    assert.equal(S.serializeEntries(5), "[]");
    assert.deepEqual(Array.from(S.parsePersisted(S.serializeEntries([]))), []);
    const out = S.serializeEntries([{ id: "open", closed: false }]);
    assert.equal(JSON.parse(out).length, 1);
    assert.equal(JSON.parse(out)[0].id, "open");
});
