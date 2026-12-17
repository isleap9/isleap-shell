.pragma library

function parseList(text) {
    const out = [];
    if (typeof text !== "string" || text === "")
        return out;
    const lines = text.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
        const line = lines[i].replace(/\r$/, "");
        if (!/^\d+\t/.test(line))
            continue;
        const tab = line.indexOf("\t");
        out.push({
            id: line.slice(0, tab),
            preview: line.slice(tab + 1),
            line: line
        });
    }
    return out;
}

function copyCommand(entry) {
    const id = entry && entry.id !== undefined && entry.id !== null ? String(entry.id) : "";
    if (!/^\d+$/.test(id))
        return ["sh", "-c", ""];
    return ["sh", "-c", "cliphist decode " + id + " | wl-copy"];
}

function shellQuote(value) {
    return "'" + String(value === undefined || value === null ? "" : value).replace(/'/g, "'\\''") + "'";
}

function deleteCommand(entry) {
    const e = entry || {};
    const line = typeof e.line === "string" && e.line !== ""
        ? e.line
        : String(e.id !== undefined && e.id !== null ? e.id : "") + "\t" + String(e.preview !== undefined && e.preview !== null ? e.preview : "");
    return ["sh", "-c", "printf '%s' " + shellQuote(line) + " | cliphist delete"];
}

function filterEntries(entries, query) {
    if (!Array.isArray(entries))
        return [];
    const q = String(query === undefined || query === null ? "" : query).trim().toLowerCase();
    if (q === "")
        return entries.slice();
    const out = [];
    for (let i = 0; i < entries.length; i++) {
        const e = entries[i] || {};
        const preview = String(e.preview === undefined || e.preview === null ? "" : e.preview).toLowerCase();
        if (preview.indexOf(q) >= 0)
            out.push(e);
    }
    return out;
}
