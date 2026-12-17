.pragma library

// Pure helpers for the utilities panel and status toasts: quick-toggle
// filtering, active-since captions and toast visibility limiting.

function pad2(n) {
    return n < 10 ? "0" + n : String(n);
}

function normalizeList(rawList) {
    if (Array.isArray(rawList))
        return rawList;
    if (rawList && rawList.values)
        return Array.from(rawList.values);
    return [];
}

function visibleQuickToggles(rawList, vpnAvailable) {
    const list = normalizeList(rawList);
    const seen = {};
    const out = [];
    for (const item of list) {
        if (!item || typeof item !== "object")
            continue;
        if (item.enabled === false || item.enabled === 0)
            continue;
        if (typeof item.id !== "string" || item.id.length === 0)
            continue;
        const id = item.id;
        if (id === "vpn" && !vpnAvailable)
            continue;
        if (seen[id])
            continue;
        seen[id] = true;
        out.push({ id: id, enabled: true });
    }
    return out;
}

function formatActiveSince(timestampMs, twelveHour) {
    const ms = Number(timestampMs);
    if (!isFinite(ms) || ms <= 0)
        return "";
    const d = new Date(ms);
    if (isNaN(d.getTime()))
        return "";
    const hours = d.getHours();
    const minutes = pad2(d.getMinutes());
    let time;
    if (twelveHour) {
        const h = hours % 12 || 12;
        time = h + ":" + minutes + (hours < 12 ? " AM" : " PM");
    } else {
        time = pad2(hours) + ":" + minutes;
    }
    return "Active since " + time;
}

function limitToasts(entries, maxToasts) {
    const max = Math.max(1, Math.floor(Number(maxToasts) || 1));
    const list = Array.isArray(entries)
        ? entries
        : (entries && typeof entries === "object" && typeof entries.values !== "undefined"
            ? Array.from(entries.values || [])
            : []);
    const out = [];
    let count = 0;
    for (const e of list) {
        if (!e)
            continue;
        if (!e.closed) {
            if (count >= max)
                break;
            count++;
            out.push(e);
        } else {
            out.push(e);
        }
    }
    return out;
}
