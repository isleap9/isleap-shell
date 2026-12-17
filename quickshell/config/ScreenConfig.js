.pragma library

// Per-monitor config overlay helpers and reactive proxy tree for Config.qml.
// Pure JS so Node tests can load it; proxy getters read QObject properties
// (global adapter values and the layer's `overrides` property) on every access
// so QML bindings track both global edits and sparse overlay file reloads.

var objectPathList = [
    "", "appearance", "appearance.transparency", "general", "general.apps", "general.idle",
    "general.battery", "background", "background.desktopClock", "background.desktopClock.background",
    "background.desktopClock.shadow", "background.visualiser", "bar", "bar.popouts", "bar.workspaces",
    "bar.activeWindow", "bar.tray", "bar.clock", "bar.scrollActions", "monitors", "drawers", "launcher",
    "launcher.prefixes", "launcher.useFuzzy", "launcher.wallpapers", "fileManager", "dashboard",
    "dashboard.weather", "dashboard.resources", "dashboard.performance", "notifications", "osd", "session",
    "session.icons", "session.commands", "sidebar", "utilities", "utilities.toasts", "utilities.vpn",
    "utilities.cards", "utilities.gameMode", "lock", "nexus", "paths", "theming", "theming.apply", "services"
];

var globalOnlyList = [
    "monitors", "fileManager", "theming", "keybinds", "services",
    "appearance.mode", "appearance.schemeType", "appearance.schemeName", "appearance.schemeFlavour",
    "appearance.contrast", "appearance.wallpaper", "appearance.wallpaperDir", "appearance.avatar",
    "appearance.customSeed", "appearance.animScale", "appearance.curvePreset", "appearance.transparency",
    "general.logo", "general.language", "general.apps", "general.idle", "general.battery",
    "bar.workspaces.workspaceIcons", "bar.workspaces.specialWorkspaceIcons", "bar.workspaces.ignoredTags",
    "bar.workspaces.windowIcons", "bar.tray.iconSubs", "bar.tray.hiddenIcons",
    "launcher.specialPrefix", "launcher.enableDangerousActions", "launcher.vimKeybinds",
    "launcher.favouriteApps", "launcher.hiddenApps", "launcher.prefixes", "launcher.useFuzzy",
    "launcher.actions", "launcher.wallpapers.dir",
    "dashboard.weather", "dashboard.resources.intervalMs", "dashboard.mediaUpdateInterval",
    "notifications.timeoutMs", "notifications.doNotDisturb", "notifications.expire", "notifications.fullscreen",
    "notifications.fullscreenExpireTimeout", "notifications.actionOnClick",
    "utilities.toasts", "utilities.vpn", "utilities.gameMode",
    "lock.enabled", "lock.enableFprint", "lock.maxFprintTries", "lock.enableFaceAuth",
    "lock.faceAuthProvider", "lock.maxFaceAuthTries", "lock.triggerFaceAuthOnWake", "lock.enableSessionControls",
    "nexus.networkRescanInterval", "paths.lyricsDir"
];

function isPlainObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

function isObjectPath(path) {
    return objectPathList.indexOf(String(path ?? "")) !== -1;
}

function isGlobalOnly(path) {
    const p = String(path ?? "");
    for (let i = 0; i < globalOnlyList.length; i++) {
        const globalPath = globalOnlyList[i];
        if (p === globalPath || p.indexOf(globalPath + ".") === 0)
            return true;
    }
    return false;
}

function isValidScreenName(name) {
    if (typeof name !== "string" || name.length === 0 || name.indexOf("..") !== -1)
        return false;
    return /^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(name);
}

function pathParts(path) {
    const value = String(path ?? "");
    return value.length === 0 ? [] : value.split(".");
}

function getAtPath(root, path) {
    const parts = pathParts(path);
    let current = root;
    for (let i = 0; i < parts.length; i++) {
        if (!isPlainObject(current) || !Object.prototype.hasOwnProperty.call(current, parts[i]))
            return undefined;
        current = current[parts[i]];
    }
    return current;
}

function setAtPath(root, path, value) {
    const parts = pathParts(path);
    const base = isPlainObject(root) ? Object.assign({}, root) : {};
    if (parts.length === 0)
        return isPlainObject(value) ? Object.assign({}, value) : base;
    let current = base;
    for (let i = 0; i < parts.length - 1; i++) {
        const key = parts[i];
        current[key] = isPlainObject(current[key]) ? Object.assign({}, current[key]) : {};
        current = current[key];
    }
    current[parts[parts.length - 1]] = value;
    return base;
}

function deleteRecursive(root, parts, index) {
    const key = parts[index];
    if (!Object.prototype.hasOwnProperty.call(root, key))
        return root;
    const next = Object.assign({}, root);
    if (index === parts.length - 1) {
        delete next[key];
        return next;
    }
    const child = root[key];
    if (!isPlainObject(child))
        return next;
    const updated = deleteRecursive(child, parts, index + 1);
    if (Object.keys(updated).length === 0)
        delete next[key];
    else
        next[key] = updated;
    return next;
}

function deleteAtPath(root, path) {
    if (!isPlainObject(root))
        return {};
    const parts = pathParts(path);
    if (parts.length === 0)
        return Object.assign({}, root);
    return deleteRecursive(root, parts, 0);
}

function parseLayerText(text) {
    const raw = String(text === undefined || text === null ? "" : text);
    if (raw.trim().length === 0)
        return { ok: true, value: {}, error: "" };
    let parsed;
    try {
        parsed = JSON.parse(raw);
    } catch (error) {
        return { ok: false, value: {}, error: "invalid json" };
    }
    if (!isPlainObject(parsed))
        return { ok: false, value: {}, error: "expected object root" };
    return { ok: true, value: parsed, error: "" };
}

function sameKind(expected, actual) {
    if (typeof actual === "undefined")
        return false;
    if (expected === null || typeof expected === "undefined")
        return true;
    if (Array.isArray(expected))
        return Array.isArray(actual);
    if (isPlainObject(expected))
        return isPlainObject(actual);
    if (typeof expected === "number")
        return typeof actual === "number" && isFinite(actual);
    if (typeof expected === "boolean" || typeof expected === "string")
        return typeof actual === typeof expected;
    return true;
}

function resolveOverride(overrides, path, globalValue) {
    if (!isPlainObject(overrides))
        return { hit: false, value: undefined };
    const value = getAtPath(overrides, path);
    if (typeof value === "undefined")
        return { hit: false, value: undefined };
    if (!sameKind(globalValue, value))
        return { hit: false, value: undefined };
    return { hit: true, value: value };
}

function hasOverride(overrides, path, globalValue) {
    return resolveOverride(overrides, path, globalValue).hit;
}

function makeRoot(globalRoot, layer) {
    function makeProxy(base, path) {
        const children = {};
        return new Proxy({}, {
            get(target, prop) {
                if (typeof prop !== "string")
                    return undefined;
                const fullPath = path.length === 0 ? prop : path + "." + prop;
                if (isObjectPath(fullPath)) {
                    if (!children[prop]) {
                        let childBase;
                        try {
                            childBase = base ? base[prop] : undefined;
                        } catch (error) {
                            childBase = undefined;
                        }
                        children[prop] = makeProxy(childBase, fullPath);
                    }
                    return children[prop];
                }
                let globalValue;
                try {
                    globalValue = base ? base[prop] : undefined;
                } catch (error) {
                    globalValue = undefined;
                }
                if (typeof globalValue === "undefined" || isGlobalOnly(fullPath))
                    return globalValue;
                const overrides = layer ? layer.overrides : null;
                const resolved = resolveOverride(overrides, fullPath, globalValue);
                return resolved.hit ? resolved.value : globalValue;
            },
            set(target, prop, value) {
                if (typeof prop !== "string" || !layer)
                    return true;
                const fullPath = path.length === 0 ? prop : path + "." + prop;
                if (isGlobalOnly(fullPath))
                    return true;
                const error = String(layer.loadError ?? "");
                if (error.length > 0)
                    return true;
                let globalValue;
                try {
                    globalValue = base ? base[prop] : undefined;
                } catch (error) {
                    globalValue = undefined;
                }
                if (isObjectPath(fullPath)) {
                    if (!isPlainObject(value))
                        return true;
                } else if (typeof globalValue === "undefined" || !sameKind(globalValue, value)) {
                    return true;
                }
                const current = isPlainObject(layer.overrides) ? layer.overrides : {};
                layer.writeOverrides(setAtPath(current, fullPath, value));
                return true;
            }
        });
    }

    return makeProxy(globalRoot, "");
}
