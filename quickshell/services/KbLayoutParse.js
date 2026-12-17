.pragma library

// Pure XKB keyboard-layout parsing for the keyboard layout popout and the
// bar layout indicator. Reads hyprctl devices JSON and the XKB rules list.

function parseDevicesLayout(text) {
    const result = { tokens: [], activeIndex: -1 };
    let data;
    try {
        data = JSON.parse(String(text ?? ""));
    } catch (error) {
        return result;
    }
    const keyboards = Array.isArray(data.keyboards) ? data.keyboards : [];
    if (keyboards.length === 0)
        return result;
    const kb = keyboards.find(entry => entry && entry.main) ?? keyboards[0];
    if (!kb)
        return result;

    const tokens = String(kb.layout ?? "")
        .split(",")
        .map(value => value.trim())
        .filter(value => value.length > 0);
    result.tokens = tokens;
    const index = Number(kb.active_layout_index);
    result.activeIndex = Number.isInteger(index) ? index : -1;
    return result;
}

function parseRuleList(text) {
    const result = {};
    const lines = String(text ?? "").split(/\r?\n/);
    let inLayout = false;
    for (const raw of lines) {
        const line = raw.trim();
        if (line.startsWith("!")) {
            inLayout = line === "! layout";
            continue;
        }
        if (!inLayout)
            continue;
        if (line.length === 0)
            break;
        const match = line.match(/^(\S+)\s+(.+?)\s*$/);
        if (match)
            result[match[1]] = match[2];
    }
    return result;
}

function shortDescription(desc) {
    const text = String(desc ?? "").trim();
    const match = text.match(/^(.*)\((.*)\)$/);
    if (!match)
        return text;
    const lang = match[1].trim();
    const region = match[2].trim().split(/[,\s-]/)[0] || match[2].trim();
    const code = region.slice(0, 2).toUpperCase();
    return lang + " (" + code + ")";
}

function prettyLabel(token, map) {
    const raw = String(token ?? "");
    const code = raw.replace(/\(.*\)$/, "").trim();
    const upper = code.toUpperCase();
    const desc = map ? map[code] : undefined;
    if (desc)
        return upper + " - " + shortDescription(desc);
    return upper + " - " + code;
}

function buildLayouts(tokens, map) {
    const list = [];
    const seen = {};
    const source = Array.isArray(tokens) ? tokens : [];
    for (let index = 0; index < source.length; index++) {
        const token = String(source[index] ?? "").trim();
        if (token.length === 0 || seen[token])
            continue;
        seen[token] = true;
        list.push({
            layoutIndex: index,
            token: token,
            label: prettyLabel(token, map || {})
        });
    }
    return list;
}

function visibleLayouts(layouts, activeIndex) {
    const list = Array.isArray(layouts) ? layouts : [];
    const active = Number(activeIndex);
    return list.filter(layout => layout.layoutIndex !== active);
}

function isLayoutDisabled(layoutIndex) {
    return Number(layoutIndex) > 3;
}
