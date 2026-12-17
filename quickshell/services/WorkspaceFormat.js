.pragma library

// Workspace labelling, display-type compatibility with isleap's legacy
// workspaceStyle, ignored window tags and special-workspace selection.

function resolveDisplayType(displayType, legacyStyle) {
    if (displayType === "icons")
        return "icons";
    if (displayType === "text")
        return "text";
    if (legacyStyle === "dots")
        return "dots";
    if (legacyStyle === "numbers")
        return "text";
    return "shapes";
}

function workspaceLabel(opts) {
    const o = opts || {};
    const focused = !!o.focused;
    const occupied = !!o.occupied;

    if (focused && o.activeLabel)
        return String(o.activeLabel);
    if ((focused || occupied) && o.occupiedLabel)
        return String(o.occupiedLabel);
    if (o.label)
        return String(o.label);

    const address = String(o.address ?? "");
    let name = address;
    if (o.name && !Number.isInteger(Number(address))) {
        const raw = String(o.name);
        const trimmed = raw.startsWith("special:") ? raw.slice("special:".length) : raw;
        name = trimmed.length > 0 ? trimmed[0] : address;
    }

    const capitalisation = String(o.capitalisation ?? "preserve").toLowerCase();
    if (capitalisation === "upper")
        return name.toUpperCase();
    if (capitalisation === "lower")
        return name.toLowerCase();
    return name;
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

function isIgnoredToplevel(ipc, ignoredTags) {
    if (!ipc || !ipc.class || !ipc.mapped)
        return true;
    const ignored = asList(ignoredTags);
    if (ignored.length === 0)
        return false;
    const tags = Array.isArray(ipc.tags) ? ipc.tags : [];
    return tags.some(tag => ignored.indexOf(String(tag).replace(/\*$/, "")) !== -1);
}

function isSpecialWorkspace(ws) {
    return !!(ws && ws.lastIpcObject && ws.lastIpcObject.type === "special");
}

function specialWorkspaces(workspaces, monitor, perMonitor) {
    return asList(workspaces).filter(ws => {
        if (!isSpecialWorkspace(ws))
            return false;
        return !perMonitor || ws.monitor === monitor;
    });
}
