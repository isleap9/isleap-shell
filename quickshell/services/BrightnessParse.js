.pragma library

// Pure parsing helpers for brightnessctl/ddcutil/asdbctl brightness output
// and brightnessctl-style value arguments.

function parseBrightnessctlInfo(text) {
    const lines = String(text ?? "").split(/\r?\n/).filter(line => line.trim().length > 0);
    if (lines.length === 0)
        return null;
    const fields = lines[0].split(",");
    if (fields.length < 5)
        return null;
    const percent = parseInt(fields[3], 10);
    const max = parseInt(fields[4], 10);
    if (Number.isNaN(percent))
        return null;
    return { percent: Math.max(0, Math.min(100, percent)), max: Number.isNaN(max) ? 0 : max };
}

function parseDdcInfo(text) {
    const match = String(text ?? "").match(/VCP\s+10\s+\w+\s+(\d+)\s+(\d+)/);
    if (!match)
        return null;
    const current = parseInt(match[1], 10);
    const max = parseInt(match[2], 10) || 100;
    if (Number.isNaN(current))
        return null;
    return { percent: Math.max(0, Math.min(100, Math.round(current * 100 / Math.max(1, max)))), max: max };
}

function parseDdcDetect(text) {
    const displays = [];
    let current = null;
    for (const raw of String(text ?? "").split(/\r?\n/)) {
        const line = raw.trim();
        if (!line)
            continue;
        const displayMatch = line.match(/^Display\s+(\d+)$/i);
        if (displayMatch) {
            if (current)
                displays.push(current);
            current = { display: Number(displayMatch[1]), bus: "", connector: "", model: "" };
            continue;
        }
        if (!current)
            continue;
        const index = line.indexOf(":");
        if (index === -1)
            continue;
        const key = line.slice(0, index).trim().toLowerCase();
        const value = line.slice(index + 1).trim();
        if (key === "i2c bus")
            current.bus = value;
        else if (key === "drm connector")
            current.connector = value;
        else if (key === "monitor")
            current.model = value;
    }
    if (current)
        displays.push(current);
    return displays;
}

function parseValueArg(arg, currentPercent) {
    let body = String(arg ?? "").trim();
    if (body.length === 0)
        return null;
    let direction = 0;
    if (body.startsWith("+")) {
        direction = 1;
        body = body.slice(1);
    } else if (body.startsWith("-")) {
        direction = -1;
        body = body.slice(1);
    } else if (body.endsWith("-")) {
        direction = -1;
        body = body.slice(0, -1);
    } else if (body.endsWith("+")) {
        direction = 1;
        body = body.slice(0, -1);
    }
    const isPercent = body.endsWith("%");
    if (isPercent)
        body = body.slice(0, -1);
    const value = Number(body);
    if (body.length === 0 || !isFinite(value))
        return null;
    const amount = isPercent ? value : value * 100;
    const current = Number(currentPercent) || 0;
    const target = direction === 0 ? amount : current + direction * amount;
    return Math.max(1, Math.min(100, Math.round(target)));
}
