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
