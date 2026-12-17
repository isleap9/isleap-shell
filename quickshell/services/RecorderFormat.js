.pragma library

// Pure formatting and parsing helpers for screen recordings written by
// gpu-screen-recorder as `recording_YYYYMMDD_HH-MM-SS.mp4`.

const NAME_RE = /^recording_(\d{4})(\d{2})(\d{2})_(\d{2})-(\d{2})-(\d{2})\.mp4$/;
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

function pad2(n) {
    return n < 10 ? "0" + n : String(n);
}

function parseRecordingName(name) {
    if (name === null || typeof name === "undefined")
        return { valid: false, date: null };
    const base = String(name).split("/").pop();
    const match = NAME_RE.exec(base);
    if (!match)
        return { valid: false, date: null };

    const year = Number(match[1]);
    const month = Number(match[2]);
    const day = Number(match[3]);
    const hour = Number(match[4]);
    const minute = Number(match[5]);
    const second = Number(match[6]);

    const date = new Date(year, month - 1, day, hour, minute, second, 0);
    if (date.getFullYear() !== year || date.getMonth() !== month - 1 ||
        date.getDate() !== day || date.getHours() !== hour ||
        date.getMinutes() !== minute || date.getSeconds() !== second) {
        return { valid: false, date: null };
    }
    return { valid: true, date: date };
}

function sortRecordingNames(input) {
    const names = typeof input === "string"
        ? input.split(/\r?\n/)
        : Array.isArray(input) ? input : [];
    const valid = [];
    for (const entry of names) {
        if (typeof entry !== "string")
            continue;
        const parsed = parseRecordingName(entry);
        if (parsed.valid)
            valid.push({ name: entry, time: parsed.date.getTime() });
    }
    valid.sort((a, b) => b.time - a.time);
    return valid.map(v => v.name);
}

function formatRecordingLabel(name, twelveHour) {
    const parsed = parseRecordingName(name);
    if (!parsed.valid)
        return "";
    const d = parsed.date;
    const hours = d.getHours();
    const minutes = pad2(d.getMinutes());
    let time;
    if (twelveHour) {
        const h = hours % 12 || 12;
        time = h + ":" + minutes + (hours < 12 ? " AM" : " PM");
    } else {
        time = pad2(hours) + ":" + minutes;
    }
    return "Recording at " + MONTHS[d.getMonth()] + " " + d.getDate() + ", " + time;
}

function formatElapsed(seconds) {
    let total = Number(seconds);
    if (!isFinite(total) || total < 0)
        total = 0;
    total = Math.floor(total);
    const hours = Math.floor(total / 3600);
    const minutes = Math.floor((total % 3600) / 60);
    const secs = total % 60;
    if (hours > 0)
        return hours + ":" + pad2(minutes) + ":" + pad2(secs);
    return minutes + ":" + pad2(secs);
}

function recordModeArgs(mode) {
    if (mode === "region")
        return ["-r"];
    if (mode === "fullscreen-sound")
        return ["-s"];
    if (mode === "region-sound")
        return ["-sr"];
    return [];
}
