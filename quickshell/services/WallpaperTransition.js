.pragma library

// Normalizes the configured wallpaper transition name to a cheap pure-QML
// transition supported by WallpaperCanvas. Unknown/empty values fall back to
// crossfade without console warnings.

var options = [
    { value: "crossfade", label: "Crossfade" },
    { value: "fade", label: "Fade" },
    { value: "zoom", label: "Zoom" },
    { value: "wipe-left", label: "Wipe left" },
    { value: "wipe-right", label: "Wipe right" },
    { value: "wipe-up", label: "Wipe up" },
    { value: "wipe-down", label: "Wipe down" }
];

function getOptions() {
    return options;
}

function normalize(value) {
    const key = String(value === undefined || value === null ? "" : value)
        .toLowerCase()
        .replace(/[^a-z0-9]/g, "");
    switch (key) {
    case "fade":
    case "fadecolour":
    case "fadecolor":
        return "fade";
    case "zoom":
    case "zoomblurpull":
    case "zoomblur":
        return "zoom";
    case "wipe":
    case "direction":
    case "directional":
    case "directionalwipe":
    case "wipeleft":
        return "wipe-left";
    case "wiperight":
        return "wipe-right";
    case "wipeup":
        return "wipe-up";
    case "wipedown":
        return "wipe-down";
    case "crossfade":
        return "crossfade";
    default:
        return "crossfade";
    }
}

function visualState(value, progress) {
    const transition = normalize(value);
    const raw = Number(progress);
    const p = isFinite(raw) ? Math.max(0, Math.min(1, raw)) : 0;
    let currentOpacity = 1;
    let incomingOpacity = 1;
    let incomingScale = 1;
    let x = 0;
    let y = 0;
    let width = 1;
    let height = 1;
    switch (transition) {
    case "fade":
        if (p <= 0.5) {
            currentOpacity = 1 - p * 2;
            incomingOpacity = 0;
        } else {
            currentOpacity = 0;
            incomingOpacity = (p - 0.5) * 2;
        }
        break;
    case "zoom":
        incomingOpacity = p;
        incomingScale = 1.06 - 0.06 * p;
        break;
    case "wipe-left":
        x = 1 - p;
        width = p;
        break;
    case "wipe-right":
        width = p;
        break;
    case "wipe-up":
        y = 1 - p;
        height = p;
        break;
    case "wipe-down":
        height = p;
        break;
    case "crossfade":
    default:
        incomingOpacity = p;
        break;
    }
    return {
        transition: transition,
        progress: p,
        currentOpacity: currentOpacity,
        incomingOpacity: incomingOpacity,
        incomingScale: incomingScale,
        x: x,
        y: y,
        width: width,
        height: height
    };
}
