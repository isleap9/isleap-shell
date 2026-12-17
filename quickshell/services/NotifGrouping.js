.pragma library

// Pure helpers for grouping notification history entries, selecting which
// entries a bulk clear targets, and filtering status toaster toasts.

function groupName(entry) {
    const name = String(entry && entry.appName != null ? entry.appName : "").trim();
    return name || "Other";
}

function normalizeTarget(appName) {
    return String(appName != null ? appName : "").trim() || "Other";
}

function pad2(n) {
    return n < 10 ? "0" + n : String(n);
}

function listOf(entries) {
    return Array.isArray(entries) ? entries : [];
}

function groupByApp(entries) {
    const map = new Map();
    for (const entry of listOf(entries)) {
        if (!entry || entry.closed)
            continue;
        const app = groupName(entry);
        let group = map.get(app);
        if (!group) {
            group = [];
            map.set(app, group);
        }
        group.push(entry);
    }
    return Array.from(map, ([app, groupEntries]) => ({ app: app, entries: groupEntries }));
}

function activeNotifs(entries, appName) {
    const target = normalizeTarget(appName);
    const out = [];
    for (const entry of listOf(entries)) {
        if (entry && !entry.closed && groupName(entry) === target)
            out.push(entry);
    }
    return out;
}

function normalizeUrgency(entry) {
    if (!entry || entry.urgency == null)
        return 1;
    const value = Number(entry.urgency);
    return Number.isFinite(value) ? value : 1;
}

function groupUrgency(notifs) {
    let max = 1;
    for (const entry of listOf(notifs)) {
        if (!entry)
            continue;
        const value = normalizeUrgency(entry);
        if (value > max)
            max = value;
    }
    return max;
}

function previewSlice(notifs, expanded, previewNum) {
    const list = listOf(notifs);
    if (expanded)
        return list.slice();
    const limit = Math.floor(Number(previewNum));
    if (!Number.isFinite(limit) || limit <= 0)
        return [];
    const out = [];
    let openCount = 0;
    for (const entry of list) {
        if (!entry)
            continue;
        out.push(entry);
        if (!entry.closed) {
            openCount++;
            if (openCount >= limit)
                break;
        }
    }
    return out;
}

function formatAge(ageMins) {
    const mins = Number(ageMins);
    if (!Number.isFinite(mins) || mins < 1)
        return "now";
    const total = Math.floor(mins);
    if (total >= 60 * 24)
        return Math.floor(total / (60 * 24)) + "d";
    if (total >= 60)
        return Math.floor(total / 60) + "h";
    return total + "m";
}

function formatTime(timestamp, twelveHour) {
    if (timestamp === null || timestamp === undefined || timestamp === "")
        return "";
    const ms = Number(timestamp);
    if (!Number.isFinite(ms))
        return "";
    const d = new Date(ms);
    if (isNaN(d.getTime()))
        return "";
    const hours = d.getHours();
    const minutes = pad2(d.getMinutes());
    if (twelveHour) {
        const h = hours % 12 || 12;
        return h + ":" + minutes + (hours < 12 ? " AM" : " PM");
    }
    return pad2(hours) + ":" + minutes;
}

function clearTargets(entries, appName, limit = 30) {
    const max = Math.floor(Number(limit));
    if (!Number.isFinite(max) || max <= 0)
        return [];
    const target = normalizeTarget(appName);
    const out = [];
    for (const entry of listOf(entries)) {
        if (!entry || entry.closed || groupName(entry) !== target)
            continue;
        out.push(entry);
        if (out.length >= max)
            break;
    }
    return out;
}

function shouldShowToasterToast(opts) {
    if (!opts || typeof opts !== "object")
        return true;
    const type = opts.type === undefined ? "info" : opts.type;
    const fullscreenActive = Boolean(opts.fullscreenActive);
    const mode = opts.mode === undefined ? "off" : opts.mode;
    if (!fullscreenActive || mode === "all" || (mode !== "off" && mode !== "important"))
        return true;
    if (mode === "off")
        return false;
    return type === "warning" || type === "error";
}
