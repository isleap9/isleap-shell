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

function queryPatch(previous, parsed) {
    if (!parsed) {
        if (previous && previous.available)
            return {};
        return { available: false };
    }
    return {
        percent: Math.max(0, Math.min(100, Math.round(Number(parsed.percent) || 0))),
        max: Number(parsed.max) || 100,
        available: true
    };
}

function coalesceSetQueue(queue, item) {
    const next = Array.from(queue || []).filter(entry => entry.screenName !== item.screenName);
    next.push(item);
    return next;
}

function buildQueryCommand(method, monitor) {
    const data = monitor || {};
    if (method === "ddcutil")
        return ["ddcutil", "--display", String(data.display ?? 0), "--sleep-multiplier", "0.2", "--brief", "getvcp", "10"];
    if (method === "brightnessctl") {
        const command = ["brightnessctl", "--machine-readable", "--class=backlight"];
        if (data.device)
            command.push("--device", String(data.device));
        command.push("info");
        return command;
    }
    if (method === "asdbctl")
        return ["asdbctl", "get"];
    return null;
}

function buildSetCommand(method, monitor, percent) {
    const data = monitor || {};
    const value = String(percent);
    if (method === "ddcutil")
        return ["ddcutil", "--display", String(data.display ?? 0), "--sleep-multiplier", "0.2", "setvcp", "10", value];
    if (method === "brightnessctl") {
        const command = ["brightnessctl", "--machine-readable", "--class=backlight"];
        if (data.device)
            command.push("--device", String(data.device));
        command.push("set", value + "%");
        return command;
    }
    if (method === "asdbctl")
        return ["asdbctl", "set", value];
    return null;
}

function parseQueryResult(method, text) {
    if (method === "ddcutil")
        return parseDdcInfo(text);
    if (method === "brightnessctl")
        return parseBrightnessctlInfo(text);
    if (method === "asdbctl") {
        const match = String(text ?? "").match(/(\d{1,3})/);
        if (!match)
            return null;
        return { percent: Math.max(0, Math.min(100, parseInt(match[1], 10))), max: 100 };
    }
    return null;
}

function matchMonitor(monitors, query) {
    const needle = String(query ?? "").trim().toLowerCase();
    if (needle.length === 0)
        return null;
    return Array.from(monitors || []).find(monitor => String(monitor.display) === needle
        || String(monitor.screenName).toLowerCase().includes(needle)
        || String(monitor.connector).toLowerCase().includes(needle)
        || String(monitor.model).toLowerCase().includes(needle)) ?? null;
}

function brightctlTarget(monitors) {
    const list = Array.from(monitors || []);
    const target = list.find(monitor => !monitor.method && /^(eDP|LVDS)/i.test(monitor.screenName))
        ?? list.find(monitor => !monitor.method) ?? null;
    return target ? target.screenName : "";
}

function ddcAssignments(monitors, text, asdbAvailable) {
    const out = [];
    for (const display of parseDdcDetect(text)) {
        const connector = String(display.connector || "").replace(/^card\d+-/, "");
        const match = Array.from(monitors || []).find(monitor => monitor.method.length === 0
            && (monitor.screenName === connector || monitor.connector === connector));
        if (!match || (String(match.model).includes("StudioDisplay") && asdbAvailable))
            continue;
        out.push({ screenName: match.screenName, display: display.display, connector: connector, model: display.model || match.model });
    }
    return out;
}
