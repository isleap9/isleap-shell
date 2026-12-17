.pragma library

// Pure helpers for lyrics backend ordering and local .lrc filename matching.

function backendOrder(preferred) {
    const value = String(preferred || "auto").toLowerCase();
    if (value === "lrclib")
        return ["lrclib", "netease", "local"];
    if (value === "netease")
        return ["netease", "local", "lrclib"];
    return ["local", "lrclib", "netease"];
}

function normalizeName(value) {
    return String(value ?? "")
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, " ")
        .replace(/\s+/g, " ")
        .trim();
}

function findLocalFile(files, artist, title) {
    const candidates = [];
    const artistName = normalizeName(artist);
    const titleName = normalizeName(title);
    if (artistName && titleName)
        candidates.push(artistName + " " + titleName);
    if (titleName)
        candidates.push(titleName);
    if (candidates.length === 0)
        return "";
    const list = Array.from(files || []);
    for (const candidate of candidates) {
        for (const file of list) {
            const base = String(file).replace(/\.lrc$/i, "");
            if (normalizeName(base) === candidate)
                return String(file);
        }
    }
    return "";
}
