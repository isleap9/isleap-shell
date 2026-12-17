.pragma library

function resolvePath(value, home) {
    const raw = String(value === undefined || value === null ? "" : value).trim();
    if (raw === "")
        return "";
    const base = String(home === undefined || home === null ? "" : home).replace(/\/+$/, "");
    if (raw === "~")
        return base;
    if (raw.startsWith("~/"))
        return base + raw.slice(1);
    if (raw.startsWith("file://")) {
        const path = raw.slice(7);
        if (!path.startsWith("/"))
            return "";
        try {
            return decodeURIComponent(path);
        } catch (e) {
            return path;
        }
    }
    if (raw.startsWith("/"))
        return raw;
    return "";
}

function assetUrl(value, home) {
    const path = resolvePath(value, home);
    if (path === "")
        return "";
    return "file://" + encodeURI(path);
}
