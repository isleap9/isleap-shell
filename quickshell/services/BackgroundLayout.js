.pragma library

// Pure geometry and visibility helpers for the background clock/visualiser
// overlay. All coordinates are screen-local and finite even for malformed
// inputs such as tiny screens, unknown clock positions or empty workspaces.

function cutoutGeometry(opts) {
    opts = opts || {};
    const width = Math.max(0, Number(opts.width) || 0);
    const height = Math.max(0, Number(opts.height) || 0);
    const frame = Math.max(0, Number(opts.frameThickness) || 0);
    const bar = Math.max(0, Number(opts.barThickness) || frame);
    const edge = opts.barHidden ? frame : bar;
    const edgeLeft = opts.barEdge === "left" ? edge : frame;
    const edgeRight = opts.barEdge === "right" ? edge : frame;
    const edgeTop = opts.barEdge === "top" ? edge : frame;
    const edgeBottom = opts.barEdge === "bottom" ? edge : frame;
    const x = edgeLeft;
    const y = edgeTop;
    const right = Math.max(x, width - edgeRight);
    const bottom = Math.max(y, height - edgeBottom);
    return {
        x: x,
        y: y,
        right: right,
        bottom: bottom,
        width: right - x,
        height: bottom - y,
        edgeLeft: edgeLeft,
        edgeRight: edgeRight,
        edgeTop: edgeTop,
        edgeBottom: edgeBottom
    };
}

function finiteOr(value, fallback) {
    const n = Number(value);
    return Number.isFinite(n) ? n : fallback;
}

function clampCoord(value, min, max) {
    const n = Number(value);
    if (!Number.isFinite(n))
        return min;
    return Math.max(min, Math.min(Math.max(min, max), n));
}

function clockAnchor(position, cutout, itemWidth, itemHeight, margin) {
    if (!cutout || typeof cutout !== "object")
        return { x: 0, y: 0 };

    const left = finiteOr(cutout.x, 0);
    const top = finiteOr(cutout.y, 0);
    const declaredWidth = Math.max(0, finiteOr(cutout.width, 0));
    const declaredHeight = Math.max(0, finiteOr(cutout.height, 0));
    const right = finiteOr(cutout.right, left + declaredWidth);
    const bottom = finiteOr(cutout.bottom, top + declaredHeight);
    const width = Math.max(0, right - left);
    const height = Math.max(0, bottom - top);

    const iw = Math.max(0, finiteOr(itemWidth, 0));
    const ih = Math.max(0, finiteOr(itemHeight, 0));
    const m = margin === undefined || margin === null || !Number.isFinite(Number(margin))
        ? 24
        : Math.max(0, Number(margin));

    const parts = typeof position === "string" ? position.split("-") : [];
    let vertical = parts[0];
    let horizontal = parts[1];
    if (!["top", "middle", "bottom"].includes(vertical) || !["left", "center", "right"].includes(horizontal)) {
        vertical = "bottom";
        horizontal = "right";
    }

    let x;
    if (horizontal === "left")
        x = left + m;
    else if (horizontal === "center")
        x = left + (width - iw) / 2;
    else
        x = right - iw - m;

    let y;
    if (vertical === "top")
        y = top + m;
    else if (vertical === "middle")
        y = top + (height - ih) / 2;
    else
        y = bottom - ih - m;

    const minX = Math.max(0, left);
    const minY = Math.max(0, top);
    const maxX = Math.max(minX, right - iw);
    const maxY = Math.max(minY, bottom - ih);
    return {
        x: clampCoord(x, minX, maxX),
        y: clampCoord(y, minY, maxY)
    };
}

function clockUseContainerColors(mode, invertColors) {
    return (String(mode).toLowerCase() === "light") !== !!invertColors;
}

function visualiserShouldShow(enabled, autoHide, workspace) {
    if (!enabled)
        return false;
    if (!autoHide)
        return true;

    const top = workspace && typeof workspace === "object" ? workspace.toplevels : null;
    if (Array.isArray(top)) {
        return top.every(t => !!(t && t.floating));
    }

    let list = [];
    if (top && typeof top === "object" && top.values != null) {
        try {
            list = Array.from(top.values || []);
        } catch (e) {
            list = [];
        }
    }
    return list.every(t => !!(t && t.lastIpcObject && t.lastIpcObject.floating));
}
