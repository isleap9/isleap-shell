.pragma library

function dashboardHoverEnabled(enabled, openOnHover, showOnHover) {
    return !!(enabled && openOnHover && showOnHover);
}

function dashboardDrag(deltaY, threshold, isOpen) {
    const d = Number(deltaY);
    const t = Math.max(1, Number(threshold) || 50);
    if (!isFinite(d))
        return "none";
    if (!isOpen && d >= t)
        return "open";
    if (isOpen && d <= -t)
        return "close";
    return "none";
}

function sessionCloseDrag(deltaY, threshold) {
    const d = Number(deltaY);
    const t = Math.max(1, Number(threshold) || 30);
    return isFinite(d) && d >= t;
}

function inOsdBand(position, center, size) {
    const p = Number(position);
    const c = Number(center);
    const s = Math.max(0, Number(size) || 0);
    if (!isFinite(p) || !isFinite(c))
        return false;
    return Math.abs(p - c) <= s / 2;
}

function drawerHoverBlockedByOsdBand(osdEnabled, osdShowOnHover, sharedEdge, position, center, size) {
    if (!(osdEnabled && osdShowOnHover && sharedEdge))
        return false;
    return inOsdBand(position, center, size);
}

function catcherHandlesDrawer(name) {
    const value = String(name === undefined || name === null ? "" : name);
    return value !== "" && value !== "launcher" && value !== "power";
}

function commandList(value) {
    if (Array.isArray(value))
        return value.map(entry => String(entry));
    if (value && typeof value === "object" && typeof value.length === "number") {
        const out = [];
        const length = Math.max(0, Math.floor(Number(value.length) || 0));
        for (let i = 0; i < length; i++)
            out.push(String(value[i]));
        return out;
    }
    return [];
}
