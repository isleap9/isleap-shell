import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

function fnBody(src, name) {
    const start = src.search(new RegExp(`function\\s+${name}\\s*\\(`));
    assert.notEqual(start, -1, `function ${name} missing`);
    const open = src.indexOf("{", start);
    let depth = 0;
    for (let i = open; i < src.length; i++) {
        if (src[i] === "{") {
            depth++;
        } else if (src[i] === "}") {
            depth--;
            if (depth === 0)
                return src.slice(open, i + 1);
        }
    }
    throw new Error(`unterminated function ${name}`);
}

function blockAfter(src, marker) {
    const start = src.indexOf(marker);
    assert.notEqual(start, -1, `${marker} missing`);
    const open = src.indexOf("{", start);
    let depth = 0;
    for (let i = open; i < src.length; i++) {
        if (src[i] === "{") {
            depth++;
        } else if (src[i] === "}") {
            depth--;
            if (depth === 0)
                return src.slice(start, i + 1);
        }
    }
    throw new Error(`unterminated block ${marker}`);
}

test("NotifEntry is a QtObject exposing the notification entry surface", () => {
    const entry = read("quickshell/services/NotifEntry.qml");
    assert.match(entry, /\bQtObject\s*\{/);
    assert.match(entry, /\bid:\s*root\b/);
    for (const prop of [
        "notification", "id", "summary", "body", "appIcon", "appName",
        "image", "desktopEntry", "hints", "expireTimeout", "urgency",
        "resident", "hasActionIcons", "actions", "time", "ageMins",
        "popup", "closed", "locks"
    ])
        assert.match(entry, new RegExp(`\\bproperty\\s+\\w+\\s+${prop}\\b`), `property ${prop}`);
    assert.match(entry, /\breadonly\s+property\s+string\s+timeStr\b/);
    assert.match(entry, /\bsignal\s+removalRequested\s*\(\s*\)/);
    for (const method of ["dismiss", "expire", "invokeAction", "lock", "unlock", "close", "updateAge"])
        assert.match(entry, new RegExp(`function\\s+${method}\\s*\\(`), `method ${method}`);
});

test("NotifEntry locks are reference-counted and defer finish until unlocked", () => {
    const entry = read("quickshell/services/NotifEntry.qml");
    assert.match(entry, /property\s+var\s+locks:\s*\[\s*\]/);

    const lockBody = fnBody(entry, "lock");
    assert.match(lockBody, /indexOf\(\s*owner\s*\)/);
    assert.match(lockBody, /\.push\(\s*owner\s*\)/);

    const unlockBody = fnBody(entry, "unlock");
    assert.match(unlockBody, /indexOf\(\s*owner\s*\)/);
    assert.match(unlockBody, /(splice|filter)/);
    assert.match(unlockBody, /closed/);
    assert.match(unlockBody, /finish\s*\(\)/);

    const closeBody = fnBody(entry, "close");
    assert.match(closeBody, /closed\s*=\s*true/);
    assert.match(closeBody, /locks\.length\s*===\s*0/);
    assert.match(closeBody, /finish\s*\(\)/);

    const finishBody = fnBody(entry, "finish");
    assert.match(finishBody, /_finished/);
    assert.match(finishBody, /removalRequested\s*\(\)/);
});

test("NotifEntry mirrors live notification fields and closes on live closed", () => {
    const entry = read("quickshell/services/NotifEntry.qml");
    assert.match(entry, /\bConnections\s*\{/);
    assert.match(entry, /target:\s*root\.notification/);
    assert.match(entry, /enabled:\s*root\.notification\s*!==\s*null/);
    for (const sig of [
        "Summary", "Body", "AppIcon", "AppName", "Image", "DesktopEntry",
        "Hints", "ExpireTimeout", "Urgency", "Resident", "HasActionIcons", "Actions"
    ])
        assert.match(entry, new RegExp(`function\\s+on${sig}Changed\\s*\\(`), `on${sig}Changed`);
    assert.match(entry, /function\s+onClosed\s*\(/);

    const closedBody = fnBody(entry, "onClosed");
    assert.match(closedBody, /_liveClosed\s*=\s*true/);
    assert.match(closedBody, /close\s*\(\)/);

    const copyBody = fnBody(entry, "copyFromLive");
    for (const field of [
        "summary", "body", "appIcon", "appName", "image",
        "desktopEntry", "hints", "expireTimeout", "urgency",
        "resident", "hasActionIcons"
    ])
        assert.match(copyBody, new RegExp(`live\\.${field}\\b`), `live.${field}`);
});

test("NotifEntry maps live actions to identifier/text/invoke safely", () => {
    const entry = read("quickshell/services/NotifEntry.qml");
    const body = fnBody(entry, "copyActions");
    assert.match(body, /identifier\s*:/);
    assert.match(body, /text\s*:/);
    assert.match(body, /invoke\s*:/);
    assert.match(body, /action\.invoke\s*\(\)/);
    assert.match(body, /try\s*\{/);
});

test("NotifEntry has a 30s age timer and formatted timeStr", () => {
    const entry = read("quickshell/services/NotifEntry.qml");
    assert.match(entry, /import\s+"NotifGrouping\.js"\s+as\s+NotifGrouping/);
    assert.match(entry, /NotifGrouping\.formatAge\(\s*root\.ageMins\s*\)/);
    assert.match(entry, /\bTimer\s*\{[\s\S]*?interval:\s*30000[\s\S]*?running:\s*!root\.closed[\s\S]*?onTriggered:\s*root\.updateAge\(\)/);
    const ageBody = fnBody(entry, "updateAge");
    assert.match(ageBody, /Date\.now\(\)\s*-\s*root\.time/);
    assert.match(ageBody, /60000/);
    assert.match(ageBody, /root\.ageMins\s*=/);
});

test("NotifEntry invokeAction calls action.invoke when present and closes unless resident", () => {
    const entry = read("quickshell/services/NotifEntry.qml");
    const body = fnBody(entry, "invokeAction");
    assert.match(body, /typeof\s+action\.invoke\s*===\s*"function"/);
    assert.match(body, /action\.invoke\(\)/);
    assert.match(body, /!root\.resident/);
    assert.match(body, /root\.close\(\)/);
});

test("NotifEntry dismiss and expire delegate to live notification or close restored entries", () => {
    const entry = read("quickshell/services/NotifEntry.qml");
    for (const method of ["dismiss", "expire"]) {
        const body = fnBody(entry, method);
        assert.match(body, new RegExp(`typeof\\s+\\w+\\.${method}\\s*===\\s*"function"`));
        assert.match(body, new RegExp(`\\.${method}\\s*\\(`));
        assert.match(body, /root\.close\(\)/);
    }
});

test("Notifs coordinates NotifEntry and NotifStorage with the sidebar popup guard", () => {
    const src = read("quickshell/services/Notifs.qml");
    assert.match(src, /import\s+"NotifStorage\.js"\s+as\s+NotifStorage/);
    assert.match(src, /\bComponent\s*\{\s*id:\s*entryComp\b/);
    assert.match(src, /NotifEntry\s*\{\s*\}/);
    assert.match(src, /entryComp\.createObject\(/);
    assert.match(src, /Drawers\.current\s*!==\s*"sidebar"/);
    assert.match(src, /!root\.doNotDisturb/);
});

test("Notifs exposes the persistent entry model API and keeps source/icon helpers", () => {
    const src = read("quickshell/services/Notifs.qml");
    assert.match(src, /property\s+var\s+entries:\s*\[\s*\]/);
    assert.match(src, /property\s+var\s+items:/);
    assert.match(src, /property\s+var\s+toasts:/);
    assert.match(src, /property\s+int\s+count:/);
    assert.match(src, /readonly\s+property\s+bool\s+doNotDisturb:/);
    for (const method of [
        "createEntry", "sync", "removeEntry", "removeToast", "clearAll",
        "dismiss", "expire", "toggleDoNotDisturb", "timeoutSeconds",
        "iconSource", "urlForPath", "desktopEntryFor", "appIconSource", "imageSource"
    ])
        assert.match(src, new RegExp(`function\\s+${method}\\s*\\(`), `method ${method}`);
});

test("Notifs persists entries via FileView with debounced saves", () => {
    const src = read("quickshell/services/Notifs.qml");
    assert.match(src, /Quickshell\.env\("HOME"\)\s*\+\s*"\/\.local\/state\/isleap-shell\/notifs\.json"/);
    const fileView = blockAfter(src, "FileView {");
    assert.match(fileView, /printErrors:\s*false/);
    assert.match(fileView, /path:\s*root\.statePath/);
    assert.match(src, /NotifStorage\.serializeEntries\(\s*root\.entries\s*\)/);
    assert.match(src, /\bTimer\s*\{[\s\S]*?interval:\s*1000[\s\S]*?repeat:\s*false[\s\S]*?onTriggered:[\s\S]*?storage\.setText\(NotifStorage\.serializeEntries\(root\.entries\)\)/);
    const schedule = fnBody(src, "scheduleSave");
    assert.match(schedule, /root\.loaded/);
    assert.match(schedule, /saveTimer\.restart\(\)/);
});

test("Notifs treats a missing file as empty without writing on initial load", () => {
    const src = read("quickshell/services/Notifs.qml");
    assert.match(src, /FileViewError\.FileNotFound/);
    const loadFailed = blockAfter(src, "onLoadFailed:");
    assert.match(loadFailed, /FileViewError\.FileNotFound/);
    assert.match(loadFailed, /root\.loaded\s*=\s*true/);
    assert.doesNotMatch(loadFailed, /setText\s*\(/);
    assert.doesNotMatch(loadFailed, /scheduleSave\s*\(/);

    const loaded = blockAfter(src, "onLoaded:");
    assert.match(loaded, /restore\s*\(/);
    assert.doesNotMatch(loaded, /setText\s*\(/);

    const restoreBody = fnBody(src, "restore");
    assert.match(restoreBody, /NotifStorage\.parsePersisted/);
    assert.doesNotMatch(restoreBody, /setText\s*\(/);
    assert.doesNotMatch(restoreBody, /scheduleSave\s*\(/);
});

test("Notifs restores persisted entries without a live notification and without popups", () => {
    const src = read("quickshell/services/Notifs.qml");
    const restoreEntry = fnBody(src, "restoreEntry");
    assert.match(restoreEntry, /notification:\s*null/);
    assert.match(restoreEntry, /popup:\s*false/);
    assert.match(restoreEntry, /closed:\s*false/);
    assert.match(restoreEntry, /actions\s*:/);

    const restore = fnBody(src, "restore");
    assert.match(restore, /NotifStorage\.parsePersisted/);
    assert.match(restore, /root\.entries\s*=/);
    assert.match(restore, /root\.sync\(\)/);
});

test("restored actions are callable no-ops while live actions route to invoke", () => {
    const notifs = read("quickshell/services/Notifs.qml");
    const restoreEntry = fnBody(notifs, "restoreEntry");
    assert.match(restoreEntry, /invoke\s*:\s*function\s*\(\s*\)\s*\{\s*\}/);
    assert.doesNotMatch(restoreEntry, /\.invoke\s*\(/);

    const entry = read("quickshell/services/NotifEntry.qml");
    const copy = fnBody(entry, "copyActions");
    assert.doesNotMatch(copy, /let\s+invoke\s*=\s*null/);
    assert.match(copy, /let\s+invoke\s*=\s*function\s*\(\s*\)\s*\{\s*\}/);
    assert.match(copy, /action\.invoke\s*\(\s*\)/);
    assert.match(copy, /out\.push\(\{\s*identifier:\s*identifier,\s*text:\s*text,\s*invoke:\s*invoke\s*\}\)/);
});

test("Notifs.toasts is oldest-first and removeToast hides the popup while keeping history", () => {
    const src = read("quickshell/services/Notifs.qml");
    const sync = fnBody(src, "sync");
    assert.match(sync, /root\.toasts\s*=\s*\[\.\.\.root\.entries\]\.reverse\(\)\.filter\(/);
    assert.match(sync, /entry\.popup/);
    assert.match(sync, /!entry\.closed/);

    const removeToast = fnBody(src, "removeToast");
    assert.match(removeToast, /entry\.popup\s*=\s*false/);
    assert.match(removeToast, /root\.sync\(\)/);
    assert.doesNotMatch(removeToast, /\.close\s*\(/);
});

test("Notifs IPC handlers keep count, list, clear, isDnd and toggleDnd", () => {
    const src = read("quickshell/services/Notifs.qml");
    assert.match(src, /\bIpcHandler\s*\{[\s\S]*?target:\s*"notifs"/);
    const ipcStart = src.indexOf('target: "notifs"');
    const ipc = src.slice(ipcStart);
    for (const [name, ret] of [
        ["count", "int"], ["list", "string"], ["clear", "void"],
        ["isDnd", "bool"], ["toggleDnd", "void"]
    ])
        assert.match(ipc, new RegExp(`function\\s+${name}\\s*\\(\\s*\\)\\s*:\\s*${ret}\\b`), name);
});
