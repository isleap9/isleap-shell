.pragma library

// Builds Hyprland Lua config-eval batches from flat "section:option" maps
// (for example game mode overrides).

function luaString(value) {
    let out = '"';
    const text = String(value);
    for (let i = 0; i < text.length; i++) {
        const ch = text[i];
        if (ch === "\\")
            out += "\\\\";
        else if (ch === '"')
            out += '\\"';
        else if (ch === "\n")
            out += "\\n";
        else {
            const code = text.charCodeAt(i);
            out += code < 0x20 ? "\\" + code.toString().padStart(3, "0") : ch;
        }
    }
    return out + '"';
}

function luaValue(value) {
    if (typeof value === "number" || typeof value === "boolean")
        return String(value);
    if (value === null || value === undefined)
        return "nil";
    return luaString(value);
}

function luaKey(part) {
    return /^[A-Za-z_][A-Za-z0-9_]*$/.test(part) ? part : "[" + luaString(part) + "]";
}

function buildBatch(options) {
    if (!options)
        return "";
    const keys = Object.keys(options);
    if (keys.length === 0)
        return "";
    const requests = [];
    for (const key of keys) {
        const parts = String(key).split(":");
        let expr = luaValue(options[key]);
        for (let i = parts.length - 1; i >= 0; i--) {
            const part = luaKey(parts[i]);
            if (i === parts.length - 1)
                expr = part + " = " + expr;
            else
                expr = part + " = { " + expr + " }";
        }
        requests.push("eval hl.config({ " + expr + " })");
    }
    return requests.join(";");
}
