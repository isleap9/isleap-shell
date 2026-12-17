.pragma library

// Pure helpers for persisting notification history entries. Kept free of QML
// imports so the Node test suite can load and exercise them directly.

const MAX_ENTRIES = 200;

function str(v) {
    return v == null ? "" : String(v);
}

function sanitizeActions(raw) {
    let source = [];
    if (Array.isArray(raw))
        source = raw;
    else if (raw && typeof raw === "object" && Array.isArray(raw.values))
        source = raw.values;
    const out = [];
    for (const action of source) {
        if (!action || typeof action !== "object")
            continue;
        const identifier = str(action.identifier);
        const text = str(action.text);
        if (!identifier && !text)
            continue;
        out.push({ identifier: identifier, text: text });
    }
    return out;
}

function sanitizeEntry(raw) {
    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return null;

    let time = Number(raw.time);
    if (!Number.isFinite(time) || time <= 0)
        time = Date.now();

    const expire = Number(raw.expireTimeout);
    const expireTimeout = Number.isFinite(expire) && expire >= 0 ? expire : 0;

    const urgencyValue = Number(raw.urgency);
    const urgency = Math.max(0, Math.min(2, Math.round(Number.isFinite(urgencyValue) ? urgencyValue : 1)));

    return {
        time: time,
        id: str(raw.id),
        summary: str(raw.summary),
        body: str(raw.body),
        appIcon: str(raw.appIcon),
        appName: str(raw.appName),
        image: str(raw.image),
        expireTimeout: expireTimeout,
        urgency: urgency,
        resident: !!raw.resident,
        hasActionIcons: !!raw.hasActionIcons,
        desktopEntry: str(raw.desktopEntry),
        actions: sanitizeActions(raw.actions)
    };
}

function parsePersisted(text) {
    if (typeof text !== "string")
        return [];
    let data;
    try {
        data = JSON.parse(text);
    } catch (e) {
        return [];
    }
    if (!Array.isArray(data))
        return [];
    const out = [];
    for (const raw of data) {
        const entry = sanitizeEntry(raw);
        if (entry)
            out.push(entry);
        if (out.length >= MAX_ENTRIES)
            break;
    }
    return out;
}

function serializeEntries(entries) {
    const source = Array.isArray(entries) ? entries : [];
    const out = [];
    for (const entry of source) {
        if (!entry || entry.closed)
            continue;
        const sanitized = sanitizeEntry(entry);
        if (sanitized)
            out.push(sanitized);
    }
    return JSON.stringify(out);
}
