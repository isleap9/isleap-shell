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

// Shell-like command token splitting for argv arrays. Single and double quotes
// group whitespace; double-quoted tokens accept \" and \\ escapes. Empty or
// whitespace input yields []. Unterminated quotes keep the remaining text as a
// token instead of throwing.
function parseCommandTokens(text) {
    if (typeof text !== "string")
        return [];
    const tokens = [];
    let current = "";
    let inToken = false;
    let quote = "";
    for (let i = 0; i < text.length; i++) {
        const ch = text[i];
        if (quote.length > 0) {
            if (ch === quote) {
                quote = "";
            } else if (ch === "\\" && quote === '"' && i + 1 < text.length) {
                const next = text[i + 1];
                if (next === '"' || next === "\\") {
                    current += next;
                    i++;
                } else {
                    current += ch;
                }
            } else {
                current += ch;
            }
            continue;
        }
        if (ch === '"' || ch === "'") {
            quote = ch;
            inToken = true;
            continue;
        }
        if (/\s/.test(ch)) {
            if (inToken) {
                tokens.push(current);
                current = "";
                inToken = false;
            }
            continue;
        }
        current += ch;
        inToken = true;
    }
    if (inToken)
        tokens.push(current);
    return tokens;
}

// Joins argv tokens for the command text fields, double-quoting empty tokens
// or tokens containing whitespace/quotes so parseCommandTokens round-trips.
function formatCommandTokens(list) {
    const tokens = asArray(list);
    const parts = [];
    for (let i = 0; i < tokens.length; i++) {
        const token = tokens[i] === undefined || tokens[i] === null ? "" : String(tokens[i]);
        if (token.length === 0 || /[\s'"]/.test(token))
            parts.push('"' + token.replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"');
        else
            parts.push(token);
    }
    return parts.join(" ");
}

// Parses a game-mode option value text: finite decimal numbers become Number,
// true/false become booleans, and anything else (including empty text) stays
// a trimmed string.
function parseOptionValue(text) {
    const raw = text === undefined || text === null ? "" : String(text);
    const trimmed = raw.trim();
    if (trimmed.length === 0)
        return "";
    if (trimmed === "true")
        return true;
    if (trimmed === "false")
        return false;
    const numberPattern = /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$/;
    if (numberPattern.test(trimmed)) {
        const number = Number(trimmed);
        if (isFinite(number))
            return number;
    }
    return trimmed;
}

var launcherAutocompleteModes = ["calc", "scheme", "variant", "wallpaper"];
var launcherSetModes = ["light", "dark"];
var launcherActionFields = [
    "name", "icon", "description", "command", "enabled", "dangerous"
];
// Legacy action fields are dropped; LauncherActions.js derives behaviour from
// command tokens instead.
var launcherRemovedFields = ["autocomplete", "setMode"];

function copyJsonValue(value) {
    if (value === undefined || value === null)
        return value;
    if (Array.isArray(value))
        return value.map(item => copyJsonValue(item));
    if (typeof value === "object")
        return JSON.parse(JSON.stringify(value));
    return value;
}

function launcherCommandTokens(value) {
    if (value === undefined || value === null || value === "")
        return [];
    if (typeof value === "string")
        return [value];
    return asArray(value).map(token => String(token));
}

function launcherModeValues(kind) {
    if (kind === "autocomplete")
        return launcherAutocompleteModes;
    if (kind === "setMode")
        return launcherSetModes;
    return [];
}

// Derives the dropdown value from a launcher action's command tokens, matching
// LauncherActions.js actionMode(): ["autocomplete", mode] or ["setMode", mode].
function launcherModeFromCommand(command, kind) {
    const tokens = launcherCommandTokens(command);
    if (tokens.length < 2 || tokens[0] !== kind)
        return "";
    return launcherModeValues(kind).indexOf(tokens[1]) !== -1 ? tokens[1] : "";
}

// Maps a dropdown selection to command tokens. Non-empty selections write the
// canonical token pair; None clears only a matching mode command, leaving an
// unrelated command untouched.
function launcherCommandWithMode(command, kind, selected) {
    const tokens = launcherCommandTokens(command);
    const value = selected === undefined || selected === null ? "" : String(selected);
    if (value.length > 0) {
        if (launcherModeValues(kind).indexOf(value) === -1)
            return tokens;
        return [kind, value];
    }
    return launcherModeFromCommand(tokens, kind).length > 0 ? [] : tokens;
}

// Normalizes custom launcher action entries for the settings editor and for
// emitted config lists. Returns fresh objects/arrays, keeps unknown extra
// fields, and drops legacy autocomplete/setMode fields because command tokens
// are the sole source of truth.
function normalizeLauncherActions(value) {
    const source = asArray(value);
    const out = [];
    for (let i = 0; i < source.length; i++) {
        const entry = source[i];
        const item = entry !== null && typeof entry === "object" && !Array.isArray(entry) ? entry : {};
        const action = {
            name: item.name === undefined || item.name === null ? "" : String(item.name),
            icon: item.icon === undefined || item.icon === null ? "" : String(item.icon),
            description: item.description === undefined || item.description === null ? "" : String(item.description),
            command: launcherCommandTokens(item.command),
            enabled: item.enabled !== false,
            dangerous: !!item.dangerous
        };
        for (const key of Object.keys(item)) {
            if (launcherActionFields.indexOf(key) === -1 && launcherRemovedFields.indexOf(key) === -1)
                action[key] = copyJsonValue(item[key]);
        }
        out.push(action);
    }
    return out;
}

// Normalizes MPRIS player alias rows for the settings editor and emitted
// config lists. Returns fresh objects/arrays, keeps unknown extra fields deep
// copied, coerces from/to to strings and keeps partial/empty rows.
function normalizePlayerAliases(value) {
    const source = asArray(value);
    const out = [];
    for (let i = 0; i < source.length; i++) {
        const entry = source[i];
        const item = entry !== null && typeof entry === "object" && !Array.isArray(entry) ? entry : {};
        const row = {
            from: item.from === undefined || item.from === null ? "" : String(item.from),
            to: item.to === undefined || item.to === null ? "" : String(item.to)
        };
        for (const key of Object.keys(item)) {
            if (key !== "from" && key !== "to")
                row[key] = copyJsonValue(item[key]);
        }
        out.push(row);
    }
    return out;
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
