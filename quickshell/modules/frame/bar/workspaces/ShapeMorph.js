.pragma library

.import "../../../../components/M3ShapePaths.js" as ShapePaths

// Samples the normalized Material shape SVGs into evenly-spaced outlines and
// interpolates between them for smooth workspace shape morphing.

var SAMPLE_COUNT = 64;
var SUBDIVISIONS = 16;
var cache = {};

function parseCubics(path) {
    const tokens = String(path || "").match(/[MCZ]|-?\d*\.?\d+(?:[eE][-+]?\d+)?/g) || [];
    const cubics = [];
    let x = 0;
    let y = 0;
    let i = 0;
    while (i < tokens.length) {
        const cmd = tokens[i++];
        if (cmd === "M") {
            x = Number(tokens[i++]);
            y = Number(tokens[i++]);
        } else if (cmd === "C") {
            const x1 = Number(tokens[i++]);
            const y1 = Number(tokens[i++]);
            const x2 = Number(tokens[i++]);
            const y2 = Number(tokens[i++]);
            const x3 = Number(tokens[i++]);
            const y3 = Number(tokens[i++]);
            cubics.push([x, y, x1, y1, x2, y2, x3, y3]);
            x = x3;
            y = y3;
        }
    }
    return cubics;
}

function cubicPoint(cubic, t) {
    const mt = 1 - t;
    const a = mt * mt * mt;
    const b = 3 * mt * mt * t;
    const c = 3 * mt * t * t;
    const d = t * t * t;
    return [
        a * cubic[0] + b * cubic[2] + c * cubic[4] + d * cubic[6],
        a * cubic[1] + b * cubic[3] + c * cubic[5] + d * cubic[7]
    ];
}

function sample(name) {
    if (cache[name])
        return cache[name];

    const cubics = parseCubics(ShapePaths.path(name));
    if (cubics.length === 0) {
        cache[name] = [];
        return cache[name];
    }

    // Dense polyline along all cubic segments.
    const dense = [];
    for (const cubic of cubics) {
        for (let k = 0; k < SUBDIVISIONS; k++)
            dense.push(cubicPoint(cubic, k / SUBDIVISIONS));
    }
    const last = cubics[cubics.length - 1];
    dense.push([last[6], last[7]]);

    // Cumulative arc length.
    const cumulative = [0];
    for (let i = 1; i < dense.length; i++) {
        const dx = dense[i][0] - dense[i - 1][0];
        const dy = dense[i][1] - dense[i - 1][1];
        cumulative.push(cumulative[i - 1] + Math.sqrt(dx * dx + dy * dy));
    }
    const total = cumulative[cumulative.length - 1] || 1;

    // Uniform samples along the outline.
    const points = [];
    let segment = 0;
    for (let i = 0; i < SAMPLE_COUNT; i++) {
        const target = total * i / SAMPLE_COUNT;
        while (segment < cumulative.length - 2 && cumulative[segment + 1] < target)
            segment++;
        const segmentLength = cumulative[segment + 1] - cumulative[segment];
        const fraction = segmentLength > 0.000001 ? (target - cumulative[segment]) / segmentLength : 0;
        const a = dense[segment];
        const b = dense[segment + 1];
        points.push([
            a[0] + (b[0] - a[0]) * fraction,
            a[1] + (b[1] - a[1]) * fraction
        ]);
    }
    cache[name] = points;
    return points;
}

// Rotates the target outline cyclically so its sampled points line up with
// the reference outline, avoiding an arbitrary twist during the morph.
function align(reference, target) {
    const n = reference.length;
    if (n === 0 || target.length !== n)
        return target;

    let bestShift = 0;
    let bestCost = Infinity;
    for (let shift = 0; shift < n; shift++) {
        let cost = 0;
        for (let i = 0; i < n; i++) {
            const j = (i + shift) % n;
            const dx = reference[i][0] - target[j][0];
            const dy = reference[i][1] - target[j][1];
            cost += dx * dx + dy * dy;
            if (cost >= bestCost)
                break;
        }
        if (cost < bestCost) {
            bestCost = cost;
            bestShift = shift;
        }
    }

    const aligned = [];
    for (let i = 0; i < n; i++)
        aligned.push(target[(i + bestShift) % n].slice());
    return aligned;
}

function interpolate(from, to, progress) {
    const n = from.length;
    const result = [];
    for (let i = 0; i < n; i++) {
        const a = from[i];
        const b = to[i];
        result.push([
            a[0] + (b[0] - a[0]) * progress,
            a[1] + (b[1] - a[1]) * progress
        ]);
    }
    return result;
}

function toPath(points) {
    if (!points || points.length === 0)
        return "";
    let path = "M" + points[0][0].toFixed(4) + " " + points[0][1].toFixed(4);
    for (let i = 1; i < points.length; i++)
        path += "L" + points[i][0].toFixed(4) + " " + points[i][1].toFixed(4);
    return path + "Z";
}
