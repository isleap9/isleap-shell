.pragma library

// Builds Hyprland 0.55 Lua dispatch expressions with defensive quoting.

function luaString(value) {
    const text = String(value ?? "");
    return '"' + text.replace(/[\x00-\x1f\\"]/g, c => "\\" + c.charCodeAt(0).toString().padStart(3, "0")) + '"';
}

function normalizeAddress(address) {
    const value = String(address ?? "").trim();
    return value.startsWith("0x") ? value.slice(2) : value;
}

function addrs(address) {
    return "address:0x" + normalizeAddress(address);
}

function focusWorkspace(ws) {
    return "hl.dsp.focus({ workspace = " + luaString(String(ws ?? "")) + " })";
}

function toggleSpecial(name) {
    const raw = String(name ?? "");
    const trimmed = raw.startsWith("special:") ? raw.slice("special:".length) : raw;
    return "hl.dsp.workspace.toggle_special(" + luaString(trimmed) + ")";
}

function moveWindowToWorkspace(address, ws, follow) {
    const doFollow = follow === undefined ? true : !!follow;
    return "hl.dsp.window.move({ window = " + luaString(addrs(address))
        + ", workspace = " + luaString(String(ws ?? ""))
        + ", follow = " + (doFollow ? "true" : "false") + " })";
}

function toggleWindowFloat(address) {
    return "hl.dsp.window.float({ window = " + luaString(addrs(address)) + " })";
}

function toggleWindowPin(address) {
    return "hl.dsp.window.pin({ window = " + luaString(addrs(address)) + " })";
}

function killWindow(address) {
    return "hl.dsp.window.kill({ window = " + luaString(addrs(address)) + " })";
}
