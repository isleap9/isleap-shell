.pragma library

// Pure parsers for nmcli terse/device-show output and related helpers.

function splitTerse(line) {
    const text = String(line ?? "");
    const fields = [];
    let current = "";
    for (let i = 0; i < text.length; i++) {
        const ch = text[i];
        if (ch === "\\" && i + 1 < text.length) {
            const next = text[i + 1];
            if (next === ":" || next === "\\") {
                current += next;
                i++;
                continue;
            }
        }
        if (ch === ":") {
            fields.push(current);
            current = "";
        } else {
            current += ch;
        }
    }
    fields.push(current);
    return fields;
}

function nonEmptyLines(text) {
    return String(text ?? "").split(/\r?\n/).filter(line => line.trim().length > 0);
}

function parseDevices(text) {
    const out = [];
    for (const line of nonEmptyLines(text)) {
        const fields = splitTerse(line);
        if (fields.length < 4)
            continue;
        out.push({
            device: fields[0],
            type: fields[1],
            state: fields[2],
            connection: fields.slice(3).join(":")
        });
    }
    return out;
}

function parseWifiList(text) {
    const out = [];
    for (const line of nonEmptyLines(text)) {
        const fields = splitTerse(line);
        if (fields.length < 4)
            continue;
        const ssid = fields[0];
        if (!ssid)
            continue;
        out.push({
            ssid: ssid,
            signal: parseInt(fields[1], 10) || 0,
            security: fields[2] || "",
            active: String(fields[3]).trim().toLowerCase() === "yes"
        });
    }
    return out;
}

function parseSavedConnections(text) {
    const out = [];
    for (const line of nonEmptyLines(text)) {
        const fields = splitTerse(line);
        if (fields.length < 2)
            continue;
        out.push({ name: fields[0], type: fields[1] });
    }
    return out;
}

function parseDeviceShowBlocks(text) {
    const blocks = [];
    let current = null;
    for (const raw of String(text ?? "").split(/\r?\n/)) {
        const line = raw.replace(/\s+$/, "");
        if (!line.trim())
            continue;
        const index = line.indexOf(":");
        if (index === -1)
            continue;
        const key = line.slice(0, index).trim();
        const value = line.slice(index + 1).trim();
        if (key === "GENERAL.DEVICE") {
            if (current)
                blocks.push(current);
            current = {};
        }
        if (!current)
            current = {};
        current[key] = value;
    }
    if (current)
        blocks.push(current);
    return blocks;
}

function cleanValue(value) {
    const text = String(value ?? "").trim();
    return text === "--" ? "" : text;
}

function indexedValues(block, prefix) {
    const pattern = new RegExp("^" + prefix.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "\\[(\\d+)\\]$");
    const found = [];
    for (const key of Object.keys(block)) {
        const match = key.match(pattern);
        if (match)
            found.push({ index: Number(match[1]), value: cleanValue(block[key]) });
    }
    found.sort((a, b) => a.index - b.index);
    return found.map(item => item.value).filter(value => value.length > 0);
}

function extractDetails(block) {
    const data = block || {};
    return {
        device: cleanValue(data["GENERAL.DEVICE"]),
        type: cleanValue(data["GENERAL.TYPE"]),
        state: cleanValue(data["GENERAL.STATE"]),
        connection: cleanValue(data["GENERAL.CONNECTION"]),
        mac: cleanValue(data["GENERAL.HWADDR"]),
        mtu: Number(data["GENERAL.MTU"] ?? 0) || 0,
        ipv4: indexedValues(data, "IP4.ADDRESS"),
        gateway4: cleanValue(data["IP4.GATEWAY"]),
        dns4: indexedValues(data, "IP4.DNS"),
        ipv6: indexedValues(data, "IP6.ADDRESS"),
        gateway6: cleanValue(data["IP6.GATEWAY"]),
        dns6: indexedValues(data, "IP6.DNS")
    };
}

function detectPasswordRequired(error) {
    const text = String(error ?? "");
    if (!text || text.includes("Connection activated") || text.includes("successfully"))
        return false;
    const phrases = [
        "Secrets were required",
        "No secrets provided",
        "802-11-wireless-security.psk",
        "password for",
        "password"
    ];
    if (phrases.some(phrase => text.includes(phrase)))
        return true;
    return text.includes("Secrets") && !text.includes("Connection activated");
}

function parseRadio(text) {
    return String(text ?? "").trim().toLowerCase() === "enabled";
}

function formatLinkSpeed(speedText) {
    const text = String(speedText ?? "").trim();
    if (text.length === 0)
        return "";
    const mbps = Number(text);
    if (!isFinite(mbps) || mbps <= 0)
        return "";
    if (mbps >= 1000) {
        const gbps = mbps / 1000;
        return String(gbps) + " Gbps";
    }
    return Math.round(mbps) + " Mbps";
}

function securityRequiresPassword(security) {
    const value = String(security ?? "").trim().toLowerCase();
    if (value.length === 0 || value === "--" || value === "open" || value === "owe")
        return false;
    return true;
}
