.pragma library

// Pure helpers for the background audio visualiser: exponential easing of
// bar values toward targets and mirrored bar geometry. All outputs are finite
// even when called with malformed settings or empty data.

function clamp(value, min, max) {
    return Math.max(min, Math.min(max, value));
}

function advance(values, targets, dtMs, duration) {
    const len = Array.isArray(targets) ? targets.length : 0;
    if (len === 0)
        return { values: [], settled: true };

    const src = values || [];
    const out = new Array(len);
    for (let i = 0; i < len; i++) {
        const v = Number(src[i]);
        out[i] = Number.isFinite(v) ? v : 0;
    }

    const dt = Number(dtMs) > 0 ? Number(dtMs) : 0;
    const dur = Number(duration) > 0 ? Number(duration) : 1;
    const alpha = 1 - Math.exp(-dt / (dur / 3));
    let settled = true;

    for (let i = 0; i < len; i++) {
        const t = Math.max(0, Math.min(1, Number(targets[i]) || 0));
        const diff = t - out[i];
        if (Math.abs(diff) > 0.001) {
            out[i] += diff * alpha;
            settled = false;
        } else {
            out[i] = t;
        }
    }
    return { values: out, settled: settled };
}

function barRects(opts) {
    const o = opts || {};
    const width = Number(o.width);
    const height = Number(o.height);
    if (!Number.isFinite(width) || width <= 0 || !Number.isFinite(height) || height <= 0)
        return [];

    const count = Math.floor(Number(o.count));
    if (!Number.isFinite(count) || count <= 0)
        return [];

    const spacing = Math.max(0, Number(o.spacing) || 0);
    const rounding = Math.max(0, Number(o.rounding) || 0);
    const centerGap = clamp(Number(o.centerGap) || 0, 0, 1);
    const sideWidth = width * (1 - centerGap) / 2;
    const slotWidth = sideWidth / count;
    const barWidth = slotWidth - spacing;
    if (barWidth <= 0)
        return [];

    const maxBarHeight = height * 0.4;
    const values = o.values || [];
    const rects = [];
    const sides = [
        { offset: 0, mirrored: true },
        { offset: width - sideWidth, mirrored: false }
    ];

    for (const side of sides) {
        for (let i = 0; i < count; i++) {
            const valueIndex = side.mirrored ? count - i - 1 : i;
            const v = clamp(Number(values[valueIndex]) || 0, 0, 1);
            const h = v * maxBarHeight;
            if (h <= 0)
                continue;
            rects.push({
                x: side.offset + i * slotWidth,
                y: height - h,
                width: barWidth,
                height: h,
                radius: Math.min(rounding, barWidth / 2, h)
            });
        }
    }
    return rects;
}
