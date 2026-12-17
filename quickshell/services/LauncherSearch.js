.pragma library

function actionPrefix(config) {
    const p = config && config.launcher && config.launcher.prefixes;
    if (!p || p.actions === undefined || p.actions === null)
        return ">";
    return String(p.actions);
}

function specialPrefix(config) {
    const l = config && config.launcher;
    if (!l || l.specialPrefix === undefined || l.specialPrefix === null)
        return "@";
    return String(l.specialPrefix);
}

function result(mode, query, field, terminalOnly) {
    return {
        mode: mode,
        query: query,
        field: field || "",
        terminalOnly: !!terminalOnly
    };
}

function parseQuery(text, config) {
    const raw = typeof text === "string" ? text : "";
    const launcher = (config && config.launcher) || {};
    const prefixes = launcher.prefixes || {};
    const action = actionPrefix(config);
    const special = specialPrefix(config);

    if (action !== "" && raw.startsWith(action)) {
        const rest = raw.slice(action.length);
        const subs = ["calc", "wallpaper", "scheme", "variant"];
        for (let i = 0; i < subs.length; i++) {
            const sub = subs[i];
            if (rest.startsWith(sub + " "))
                return result(sub, rest.slice(sub.length + 1), "", false);
        }
        return result("actions", rest, "", false);
    }

    if (special !== "" && raw.startsWith(special)) {
        const rest = raw.slice(special.length);
        const fields = {
            i: "id",
            c: "categories",
            d: "comment",
            e: "exec",
            w: "startupClass",
            g: "genericName",
            k: "keywords",
            t: ""
        };
        const keys = Object.keys(fields);
        for (let i = 0; i < keys.length; i++) {
            const key = keys[i];
            if (rest.startsWith(key + " "))
                return result("apps", rest.slice(2), fields[key], key === "t");
        }
    }

    const calcPrefix = prefixes.calc === undefined || prefixes.calc === null
        ? "="
        : String(prefixes.calc);
    if (calcPrefix !== "" && raw.startsWith(calcPrefix))
        return result("calc", raw.slice(calcPrefix.length), "", false);

    if (raw === "wall" || raw.startsWith("wall "))
        return result("wallpaper", raw === "wall" ? "" : raw.slice(5), "", false);
    if (raw === ":w" || raw.startsWith(":w "))
        return result("wallpaper", raw === ":w" ? "" : raw.slice(3), "", false);

    const emojiPrefix = prefixes.emoji === undefined || prefixes.emoji === null
        ? ":"
        : String(prefixes.emoji);
    if (emojiPrefix !== "" && raw.startsWith(emojiPrefix))
        return result("emoji", raw.slice(emojiPrefix.length), "", false);

    return result("auto", raw, "", false);
}

function regexify(pattern) {
    const s = String(pattern === undefined || pattern === null ? "" : pattern);
    if (s.startsWith("^") && s.endsWith("$"))
        return s;
    return "^" + s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "$";
}

function matchesRegexList(value, patterns) {
    if (!Array.isArray(patterns) || patterns.length === 0)
        return false;
    const v = String(value === undefined || value === null ? "" : value);
    for (let i = 0; i < patterns.length; i++) {
        try {
            if (new RegExp(regexify(patterns[i])).test(v))
                return true;
        } catch (e) {
            // Malformed pattern: ignore it and keep checking the rest.
        }
    }
    return false;
}

function fuzzyToken(haystack, token) {
    const idx = haystack.indexOf(token);
    if (idx >= 0) {
        let score = 100 + token.length * 10 - idx * 0.5;
        if (idx === 0)
            score += 50;
        else if (/[\s\-_/.]/.test(haystack.charAt(idx - 1)))
            score += 25;
        return score;
    }

    let hi = 0;
    let score = 0;
    let previous = -2;
    for (let qi = 0; qi < token.length; qi++) {
        const ch = token.charAt(qi);
        let found = -1;
        while (hi < haystack.length) {
            if (haystack.charAt(hi) === ch) {
                found = hi;
                hi++;
                break;
            }
            hi++;
        }
        if (found < 0)
            return -1;
        score += 10;
        if (found === previous + 1)
            score += 5;
        if (found === 0)
            score += 15;
        else if (/[\s\-_/.]/.test(haystack.charAt(found - 1)))
            score += 8;
        if (previous >= 0 && found > previous + 1)
            score -= Math.min(5, (found - previous - 1) * 0.5);
        previous = found;
    }
    return score;
}

function scoreText(haystack, query, fuzzy) {
    const rawQuery = String(query === undefined || query === null ? "" : query).trim();
    if (rawQuery === "")
        return 1;
    const h = String(haystack === undefined || haystack === null ? "" : haystack).toLowerCase();
    const tokens = rawQuery.toLowerCase().split(/\s+/).filter(t => t.length > 0);
    if (tokens.length === 0)
        return 1;

    if (!fuzzy) {
        let score = 0;
        for (let i = 0; i < tokens.length; i++) {
            const idx = h.indexOf(tokens[i]);
            if (idx < 0)
                return -1;
            score += 100 + tokens[i].length * 10 - idx;
            if (idx === 0)
                score += 20;
        }
        return score;
    }

    let total = 0;
    for (let i = 0; i < tokens.length; i++) {
        const s = fuzzyToken(h, tokens[i]);
        if (s < 0)
            return -1;
        total += s;
    }
    return total;
}

function scoreFields(fields, query, fuzzy) {
    if (!Array.isArray(fields) || fields.length === 0)
        return String(query === undefined || query === null ? "" : query).trim() === "" ? 1 : -1;
    const rawQuery = String(query === undefined || query === null ? "" : query).trim();
    if (rawQuery === "")
        return 1;

    if (!fuzzy) {
        const joined = fields.map(f => String(f && f.text !== undefined && f.text !== null ? f.text : "")).join(" ");
        return scoreText(joined, rawQuery, false);
    }

    let total = 0;
    let matched = false;
    for (let i = 0; i < fields.length; i++) {
        const f = fields[i] || {};
        const s = scoreText(f.text, rawQuery, true);
        if (s > 0) {
            const weight = typeof f.weight === "number" ? f.weight : 1;
            total += s * weight;
            matched = true;
        }
    }
    return matched ? total : -1;
}

function compareApps(a, b) {
    const ax = a || {};
    const bx = b || {};
    if (!!ax.favourite !== !!bx.favourite)
        return ax.favourite ? -1 : 1;
    const af = Number(ax.frequency) || 0;
    const bf = Number(bx.frequency) || 0;
    if (af !== bf)
        return af > bf ? -1 : 1;
    return String(ax.name || "").localeCompare(String(bx.name || ""));
}

function terminalCommand(command, terminal) {
    const cmd = Array.isArray(command) ? Array.from(command) : [];
    const term = Array.isArray(terminal) ? Array.from(terminal) : [];
    return term.concat(["-e"], cmd);
}

function shellQuote(value) {
    return "'" + String(value === undefined || value === null ? "" : value).replace(/'/g, "'\\''") + "'";
}

function parseFrequencies(text) {
    const out = {};
    if (typeof text !== "string" || text.trim() === "")
        return out;
    let data;
    try {
        data = JSON.parse(text);
    } catch (e) {
        return out;
    }
    if (!data || typeof data !== "object" || Array.isArray(data))
        return out;
    const map = data.frequencies;
    if (!map || typeof map !== "object" || Array.isArray(map))
        return out;
    const keys = Object.keys(map);
    for (let i = 0; i < keys.length; i++) {
        const key = keys[i];
        if (key === "__proto__" || key === "constructor" || key === "prototype")
            continue;
        const value = typeof map[key] === "number"
            ? map[key]
            : (typeof map[key] === "string" && map[key].trim() !== "" ? Number(map[key]) : NaN);
        if (isFinite(value) && value >= 0)
            out[key] = value;
    }
    return out;
}

function formatFrequencies(map) {
    return JSON.stringify({ frequencies: map && typeof map === "object" ? map : {} });
}
