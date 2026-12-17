.pragma library

// Pure policy and formatting helpers for floating bar popouts. Kept free of
// QML imports so node --test can load this file directly.

var VALID_NAMES = [
    "activewindow", "audio", "network", "wirelesspassword", "bluetooth",
    "battery", "kblayout", "lockstatus", "traymenu"
];

function isValidPopoutName(name) {
    return VALID_NAMES.indexOf(String(name ?? "")) !== -1;
}

function statusPopoutName(id, config) {
    if (!config || !config.bar || !config.bar.popouts || !config.bar.popouts.statusIcons)
        return "";
    switch (id) {
    case "lockStatus":
        return "lockstatus";
    case "kbLayout":
        return "kblayout";
    case "microphone":
    case "audio":
        return "audio";
    case "network":
        return "network";
    case "bluetooth":
        return "bluetooth";
    case "battery":
        return "battery";
    default:
        return "";
    }
}

function activeWindowPopoutMode(config) {
    const bar = config && config.bar;
    if (!bar || !bar.popouts || !bar.popouts.activeWindow)
        return "off";
    return bar.activeWindow && bar.activeWindow.showOnHover ? "hover" : "click";
}

function asList(value) {
    if (!value)
        return [];
    if (Array.isArray(value))
        return value;
    if (typeof value.values !== "undefined")
        return Array.from(value.values || []);
    return [];
}

function filterTrayEntries(entries, hiddenIcons) {
    const hidden = asList(hiddenIcons);
    return asList(entries).filter(entry => !!entry && !entry.passive && hidden.indexOf(entry.id) === -1);
}

function isRawIconSource(value) {
    const text = String(value ?? "");
    return text.startsWith("image://") || text.startsWith("file://")
        || text.startsWith("qrc:/") || text.startsWith("/");
}

function resolveTrayIcon(id, icon, subs) {
    for (const sub of asList(subs)) {
        if (!sub || sub.id !== id)
            continue;
        if (sub.image)
            return { source: "image", value: String(sub.image) };
        if (sub.icon) {
            const value = String(sub.icon);
            return isRawIconSource(value)
                ? { source: "raw", value: value }
                : { source: "icon", value: value };
        }
    }

    const raw = String(icon ?? "");
    if (raw.indexOf("?path=") !== -1) {
        const parts = raw.split("?path=");
        const namePart = parts[0];
        const path = parts.slice(1).join("?path=");
        const slash = Math.max(namePart.lastIndexOf("/"), namePart.lastIndexOf("\\"));
        const file = slash !== -1 ? namePart.slice(slash + 1) : namePart;
        return { source: "themed", themed: file, fallback: path + "/" + file };
    }
    if (isRawIconSource(raw))
        return { source: "raw", value: raw };
    return { source: "icon", value: raw };
}

function hasMenuEntries(model) {
    if (!model)
        return false;
    const list = Array.isArray(model)
        ? model
        : (model.values !== undefined ? Array.from(model.values || []) : []);
    for (const entry of list) {
        if (entry && entry.isSeparator !== true)
            return true;
    }
    return false;
}

function editPassword(buffer, action) {
    const text = String(buffer ?? "");
    const act = action || {};
    if (act.type === "append")
        return text + String(act.text ?? "");
    if (act.type === "backspace")
        return act.ctrl ? "" : text.slice(0, -1);
    if (act.type === "clear")
        return "";
    return text;
}

function canConnectPassword(buffer, connecting) {
    return !connecting && String(buffer ?? "").length > 0;
}

function formatDuration(seconds) {
    const total = Math.max(0, Math.floor(Number(seconds) || 0));
    const day = Math.floor(total / 86400);
    const hr = Math.floor(total / 3600) % 24;
    const min = Math.floor(total / 60) % 60;
    const parts = [];
    if (day > 0)
        parts.push(day === 1 ? "1 day" : day + " days");
    if (hr > 0)
        parts.push(hr === 1 ? "1 hour" : hr + " hours");
    if (min > 0)
        parts.push(min === 1 ? "1 min" : min + " mins");
    return parts.join(", ");
}

function sortNetworksForPopout(networks) {
    const list = asList(networks).slice();
    list.sort((a, b) => {
        const active = (b && b.active ? 1 : 0) - (a && a.active ? 1 : 0);
        if (active !== 0)
            return active;
        return (Number(b && b.signal) || 0) - (Number(a && a.signal) || 0);
    });
    return list;
}

function sortBluetoothDevices(devices) {
    const list = asList(devices).filter(device => !!device).slice();
    list.sort((a, b) => {
        const connected = (b.connected ? 1 : 0) - (a.connected ? 1 : 0);
        if (connected !== 0)
            return connected;
        const paired = (b.paired ? 1 : 0) - (a.paired ? 1 : 0);
        if (paired !== 0)
            return paired;
        const named = (a.deviceName ? 0 : 1) - (b.deviceName ? 0 : 1);
        if (named !== 0)
            return named;
        return String(a.name ?? "").localeCompare(String(b.name ?? ""));
    });
    return list;
}

function shouldCloseOnLeave(state) {
    if (!state)
        return true;
    if (state.pinned || state.keyboardActive || state.detached)
        return false;
    if (Number(state.trayDepth) > 1)
        return false;
    return true;
}

function fallbackAnchor(edge, width, height) {
    const w = Number(width) || 0;
    const h = Number(height) || 0;
    if (edge === "top" || edge === "bottom")
        return { x: w / 2, y: 0 };
    return { x: 0, y: h / 2 };
}

function popoutWidth(name) {
    switch (name) {
    case "activewindow":
        return 400;
    case "audio":
    case "network":
    case "kblayout":
        return 320;
    case "wirelesspassword":
        return 400;
    case "bluetooth":
    case "traymenu":
        return 300;
    case "battery":
        return 250;
    case "lockstatus":
        return 220;
    default:
        return 0;
    }
}
