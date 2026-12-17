.pragma library

// Pure helpers for wallpaper media classification and shell-coordinated awww
// fallback outputs. All inputs are tolerated including malformed/null values.

function mediaKind(path) {
    const value = String(path === undefined || path === null ? "" : path).trim();
    if (value.length === 0)
        return "";
    if (/\.(mp4|mkv|webm|mov|avi)$/i.test(value))
        return "video";
    if (/\.gif$/i.test(value))
        return "gif";
    return "image";
}

function inShellActive(background) {
    return !!(background && background.enabled && background.wallpaperEnabled);
}

function desiredAwwwOutputs(entries, wallpaper) {
    if (mediaKind(wallpaper) !== "image" || !Array.isArray(entries))
        return [];
    const outputs = [];
    for (const entry of entries) {
        if (!entry || typeof entry !== "object" || entry.inShell === true)
            continue;
        const name = typeof entry.name === "string" ? entry.name.trim() : "";
        if (name.length === 0 || outputs.indexOf(name) !== -1)
            continue;
        outputs.push(name);
    }
    return outputs;
}

function pathToUrl(path) {
    const value = String(path === undefined || path === null ? "" : path);
    if (value.length === 0)
        return "";
    const parts = value.split("/");
    return "file://" + parts.map(part => encodeURIComponent(part)).join("/");
}
