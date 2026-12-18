.pragma library

// Pure helper functions shared by settings editors. No QML imports here so the
// helpers can be unit tested directly from Node.

function asArray(value) {
    if (Array.isArray(value))
        return value.slice();
    if (value && typeof value === "object" && Array.isArray(value.values))
        return value.values.slice();
    return [];
}

function parseCurveText(text) {
    if (typeof text !== "string")
        return { valid: false, values: [] };
    const trimmed = text.trim();
    if (trimmed.length === 0)
        return { valid: false, values: [] };

    const numberPattern = /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$/;
    const tokens = trimmed.split(/[\s,]+/);
    const values = [];
    for (const token of tokens) {
        if (!numberPattern.test(token))
            return { valid: false, values: [] };
        const number = Number(token);
        if (!isFinite(number))
            return { valid: false, values: [] };
        values.push(number);
    }
    if (values.length < 6 || values.length % 6 !== 0)
        return { valid: false, values: [] };
    return { valid: true, values };
}

function formatCurveText(values) {
    return asArray(values).join(", ");
}

var quickToggleIds = [
    "wifi", "bluetooth", "mic", "settings",
    "gameMode", "wallpaperPlaying", "dnd", "vpn"
];

// Normalizes the scoped quick toggle list for the editor. Known entries keep
// their input order so reorder edits persist; missing known ids are appended
// disabled in default order and unknown entries are preserved at the end.
function normalizeQuickToggles(value) {
    const input = asArray(value);
    const seen = {};
    const known = [];
    const extras = [];
    for (let i = 0; i < input.length; i++) {
        const entry = input[i];
        if (!entry || typeof entry !== "object")
            continue;
        const id = typeof entry.id === "string" ? entry.id : "";
        if (id.length === 0 || seen[id])
            continue;
        seen[id] = true;
        const item = { id: id, enabled: entry.enabled === true || entry.enabled === 1 };
        if (quickToggleIds.indexOf(id) !== -1)
            known.push(item);
        else
            extras.push(item);
    }
    for (let i = 0; i < quickToggleIds.length; i++) {
        const id = quickToggleIds[i];
        if (seen[id])
            continue;
        seen[id] = true;
        known.push({ id: id, enabled: false });
    }
    return known.concat(extras);
}

function clampNumber(value, min, max, fallback) {
    let number;
    if (typeof value === "number")
        number = value;
    else if (typeof value === "string" && value.trim().length > 0)
        number = Number(value);
    else
        return fallback;
    if (isNaN(number))
        return fallback;
    if (typeof min === "number" && isFinite(min) && number < min)
        number = min;
    if (typeof max === "number" && isFinite(max) && number > max)
        number = max;
    return number;
}
