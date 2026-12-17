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

function isConnectedState(state) {
    return /^connected(\s|$)/.test(String(state ?? ""));
}

function buildConnectCommand(ssid, password) {
    const command = ["nmcli", "--wait", "30", "device", "wifi", "connect", String(ssid ?? "")];
    if (String(password ?? "").length > 0)
        command.push("password", String(password));
    return command;
}

function mergeNetworks(rows, savedSsids, connectingSsid) {
    const savedLower = Array.from(savedSsids || []).map(ssid => String(ssid).toLowerCase());
    const connecting = String(connectingSsid || "").toLowerCase();
    const bySsid = {};
    for (const row of Array.from(rows || [])) {
        const key = row.ssid.toLowerCase();
        const existing = bySsid[key];
        if (!existing || row.signal > existing.signal || (row.active && !existing.active))
            bySsid[key] = row;
    }
    return Object.keys(bySsid).map(key => {
        const row = bySsid[key];
        return {
            ssid: row.ssid,
            signal: row.signal,
            security: row.security,
            active: row.active,
            saved: savedLower.indexOf(key) !== -1,
            connecting: connecting.length > 0 && connecting === key
        };
    });
}

function summarizeDevices(rows) {
    const list = Array.from(rows || []);
    const wifi = [];
    const ethernet = [];
    const connected = [];
    for (const row of list) {
        if (row.type === "wifi")
            wifi.push(row.device);
        else if (row.type === "ethernet")
            ethernet.push(row.device);
        if (row.type !== "loopback" && isConnectedState(row.state))
            connected.push(row);
    }
    const wifiRow = connected.find(row => row.type === "wifi") ?? null;
    const ethernetRow = connected.find(row => row.type === "ethernet") ?? null;
    const chosen = wifiRow ?? ethernetRow ?? connected[0] ?? null;
    return {
        wirelessInterfaces: wifi,
        ethernetInterfaces: ethernet,
        ethernetRows: list.filter(row => row.type === "ethernet"),
        isConnected: connected.length > 0,
        activeInterface: chosen ? chosen.device : "",
        activeConnection: chosen ? chosen.connection : "",
        ethernetDevice: ethernetRow ? ethernetRow.device : (list.find(row => row.type === "ethernet")?.device ?? "")
    };
}

function ethernetDeviceList(rows, speedDevice, speed, detailDevice, details) {
    return Array.from(rows || []).map(row => ({
        name: row.device,
        state: row.state,
        connection: row.connection,
        connected: isConnectedState(row.state),
        speed: row.device === speedDevice ? speed : "",
        details: row.device === detailDevice ? details : null
    }));
}

function parseConnectionInfo(text) {
    const result = {};
    for (const line of String(text ?? "").split(/\r?\n/)) {
        if (!line.trim())
            continue;
        const fields = splitTerse(line);
        if (fields.length >= 2)
            result[fields[0]] = fields.slice(1).join(":");
    }
    return result;
}

function resolveForgetName(ssid, ssidToName, savedConnections) {
    const key = String(ssid ?? "").toLowerCase();
    const mapped = (ssidToName || {})[key] || "";
    if (mapped.length > 0)
        return mapped;
    return Array.from(savedConnections || []).find(entry => String(entry).toLowerCase() === key) || "";
}
