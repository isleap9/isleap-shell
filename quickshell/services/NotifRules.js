.pragma library

function shouldShowPopup(dnd, fullscreenMode, fullscreenActive) {
    if (dnd)
        return false;
    if (String(fullscreenMode ?? "on") === "off" && fullscreenActive)
        return false;
    return true;
}

function expireDelayMs(opts) {
    const o = opts && typeof opts === "object" ? opts : {};
    const fullscreen = !!o.fullscreenActive;
    const expire = o.expire !== false;
    if (!expire && !fullscreen)
        return 0;
    const app = Number(o.appTimeoutMs);
    if (isFinite(app) && app > 0)
        return app;
    if (fullscreen) {
        const f = Number(o.fullscreenExpireTimeout);
        return isFinite(f) && f > 0 ? f : 2000;
    }
    const t = Number(o.timeoutMs);
    return isFinite(t) && t > 0 ? t : 6000;
}

function actionClickAction(actions, actionOnClick, button) {
    if (!actionOnClick || button !== "left")
        return null;
    if (!Array.isArray(actions))
        return null;
    const filtered = actions.filter(a => a && a.identifier !== "default");
    return filtered.length === 1 ? filtered[0] : null;
}

function clampClearThreshold(value) {
    const n = Number(value);
    if (!isFinite(n))
        return 0.3;
    return Math.max(0.05, Math.min(1, n));
}

function clampExpandThreshold(value) {
    const n = Number(value);
    if (!isFinite(n))
        return 20;
    return Math.max(1, Math.min(200, n));
}

function isMarkdownBody(body) {
    return /[<*_`#\[\]]/.test(String(body === undefined || body === null ? "" : body));
}
