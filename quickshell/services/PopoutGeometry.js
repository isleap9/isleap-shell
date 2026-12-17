.pragma library

// Pure placement math for floating bar popouts: one card at a time next to
// the bar edge, centered on the anchor along that edge and clamped inside the
// frame cutout. Matches Caelestia's left-bar ClipWrapper geometry (flush to
// the frame cutout, no extra margin); right/top/bottom mirror the same rules.
// Returns finite values even for zero-size screens.

function clamp(value, min, max) {
    return Math.max(min, Math.min(Math.max(min, max), value));
}

// If the popup would sit within `snap` px of a perpendicular frame edge,
// snap it flush to that edge so it merges with the frame instead of leaving
// a thin gap.
function snapToEdge(value, min, max, snap) {
    const pos = clamp(value, min, max);
    const distance = Math.max(0, Number(snap) || 0);
    if (distance <= 0)
        return pos;
    const dMin = pos - min;
    const dMax = max - pos;
    if (dMin <= distance && dMin <= dMax)
        return min;
    if (dMax <= distance)
        return max;
    return pos;
}

function place(opts) {
    const o = opts || {};
    const width = Math.max(0, Number(o.width) || 0);
    const height = Math.max(0, Number(o.height) || 0);
    const edge = o.edge || "left";
    const barThickness = Math.max(0, Number(o.barThickness) || 0);
    const frameThickness = Math.max(0, Number(o.frameThickness) || 0);
    const snap = Math.max(0, Number(o.snap) || 0);

    const edgeLeft = edge === "left" ? barThickness : frameThickness;
    const edgeRight = edge === "right" ? barThickness : frameThickness;
    const edgeTop = edge === "top" ? barThickness : frameThickness;
    const edgeBottom = edge === "bottom" ? barThickness : frameThickness;

    const cutoutLeft = edgeLeft;
    const cutoutTop = edgeTop;
    const cutoutRight = width - edgeRight;
    const cutoutBottom = height - edgeBottom;

    const anchorX = Number(o.anchorX) || 0;
    const anchorY = Number(o.anchorY) || 0;

    if (edge === "left" || edge === "right") {
        const availWidth = Math.max(0, cutoutRight - cutoutLeft);
        const availHeight = Math.max(0, cutoutBottom - cutoutTop);
        const cardWidth = Math.max(0, Math.min(Number(o.cardWidth) || 0, availWidth));
        const cardHeight = Math.max(0, Math.min(Number(o.cardHeight) || 0, availHeight));
        const x = edge === "left" ? cutoutLeft : cutoutRight - cardWidth;
        const minY = cutoutTop;
        const maxY = cutoutBottom - cardHeight;
        const y = snapToEdge(anchorY - cardHeight / 2, minY, maxY, snap);
        return { x: x, y: y, width: cardWidth, height: cardHeight };
    }

    const availWidth = Math.max(0, cutoutRight - cutoutLeft);
    const availHeight = Math.max(0, cutoutBottom - cutoutTop);
    const cardWidth = Math.max(0, Math.min(Number(o.cardWidth) || 0, availWidth));
    const cardHeight = Math.max(0, Math.min(Number(o.cardHeight) || 0, availHeight));
    const y = edge === "top" ? cutoutTop : cutoutBottom - cardHeight;
    const minX = cutoutLeft;
    const maxX = cutoutRight - cardWidth;
    const x = snapToEdge(anchorX - cardWidth / 2, minX, maxX, snap);
    return { x: x, y: y, width: cardWidth, height: cardHeight };
}

function centered(opts) {
    const o = opts || {};
    const width = Math.max(0, Number(o.width) || 0);
    const height = Math.max(0, Number(o.height) || 0);
    const itemWidth = Math.max(0, Math.min(Number(o.itemWidth) || 0, width));
    const itemHeight = Math.max(0, Math.min(Number(o.itemHeight) || 0, height));
    return {
        x: (width - itemWidth) / 2,
        y: (height - itemHeight) / 2,
        width: itemWidth,
        height: itemHeight
    };
}
