.pragma library

// Token defaults, validation/resolution helpers and reactive token proxy root
// for Appearance.qml. Global overrides live in tokens.json; per-screen layers
// only affect radii/spacing/fonts (anim is global-only).

var defaults = {
    radii: { iconHover: 14, small: 12, medium: 16, card: 24, cardLarge: 28, drawer: 36, flare: 28 },
    spacing: { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 },
    fonts: {
        body: 14, secondary: 13, caption: 12, sectionTitle: 16, pageTitle: 28, clock: 168, terminal: 14,
        weightLight: 300, weightRegular: 400, weightMedium: 500
    },
    anim: {
        small: 200, normal: 400, large: 600, extraLarge: 1000,
        fastSpatial: 350, defaultSpatial: 500, slowSpatial: 650,
        fastEffects: 150, defaultEffects: 200, slowEffects: 300,
        curves: {
            emphasized: [0.05, 0, 2.0 / 15.0, 0.06, 1.0 / 6.0, 0.4, 5.0 / 24.0, 0.82, 0.25, 1, 1, 1],
            emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1],
            emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1],
            standard: [0.2, 0, 0, 1, 1, 1],
            standardAccel: [0.3, 0, 1, 1, 1, 1],
            standardDecel: [0, 0, 0, 1, 1, 1],
            fastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1],
            defaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1],
            slowSpatial: [0.39, 1.29, 0.35, 0.98, 1, 1],
            fastEffects: [0.31, 0.94, 0.34, 1, 1, 1],
            defaultEffects: [0.34, 0.8, 0.34, 1, 1, 1],
            slowEffects: [0.34, 0.88, 0.34, 1, 1, 1]
        }
    }
};

function deepFreeze(value) {
    if (value === null || typeof value !== "object")
        return value;
    Object.freeze(value);
    for (const key of Object.keys(value))
        deepFreeze(value[key]);
    return value;
}
deepFreeze(defaults);

var radiiKeys = ["iconHover", "small", "medium", "card", "cardLarge", "drawer", "flare"];
var spacingKeys = ["xs", "sm", "md", "lg", "xl", "xxl"];
var sizeFontKeys = ["body", "secondary", "caption", "sectionTitle", "pageTitle", "clock", "terminal"];
var weightFontKeys = ["weightLight", "weightRegular", "weightMedium"];
var durationKeys = ["small", "normal", "large", "extraLarge", "fastSpatial", "defaultSpatial",
    "slowSpatial", "fastEffects", "defaultEffects", "slowEffects"];
var curveKeys = ["emphasized", "emphasizedAccel", "emphasizedDecel", "standard", "standardAccel",
    "standardDecel", "fastSpatial", "defaultSpatial", "slowSpatial", "fastEffects", "defaultEffects", "slowEffects"];
var objectPaths = ["", "radii", "spacing", "fonts", "anim", "anim.curves"];

function getDefaults() { return defaults; }
function isPlainObject(value) { return value !== null && typeof value === "object" && !Array.isArray(value); }
function isObjectPath(path) { return objectPaths.indexOf(String(path ?? "")) !== -1; }
function isGlobalOnly(path) { const p = String(path ?? ""); return p === "anim" || p.indexOf("anim.") === 0; }
function pathParts(path) { const value = String(path ?? ""); return value.length === 0 ? [] : value.split("."); }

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
    return parts.length === 0 ? Object.assign({}, root) : deleteRecursive(root, parts, 0);
}

function finiteNumber(value) { return typeof value === "number" && isFinite(value); }
function nonNegative(value) { return finiteNumber(value) && value >= 0; }
function positive(value) { return finiteNumber(value) && value > 0; }

function validCurve(value) {
    if (!Array.isArray(value) || value.length < 6 || value.length % 6 !== 0)
        return false;
    for (let i = 0; i < value.length; i++) {
        if (!finiteNumber(value[i]))
            return false;
    }
    return true;
}

function validValue(path, value) {
    const p = String(path ?? "");
    if (p.indexOf("anim.curves.") === 0)
        return curveKeys.indexOf(p.slice("anim.curves.".length)) !== -1 && validCurve(value);
    if (p.indexOf("anim.") === 0)
        return durationKeys.indexOf(p.slice("anim.".length)) !== -1 && nonNegative(value);
    if (p.indexOf("radii.") === 0)
        return radiiKeys.indexOf(p.slice("radii.".length)) !== -1 && nonNegative(value);
    if (p.indexOf("spacing.") === 0)
        return spacingKeys.indexOf(p.slice("spacing.".length)) !== -1 && nonNegative(value);
    if (p.indexOf("fonts.") === 0) {
        const key = p.slice("fonts.".length);
        if (sizeFontKeys.indexOf(key) !== -1)
            return positive(value);
        if (weightFontKeys.indexOf(key) !== -1)
            return finiteNumber(value);
    }
    return false;
}

function hasOverride(overrides, path) {
    if (!isPlainObject(overrides))
        return false;
    const value = getAtPath(overrides, path);
    return typeof value !== "undefined" && validValue(path, value);
}

function resolveValue(path, globalOverrides, screenOverrides, useScreen) {
    const p = String(path ?? "");
    if (useScreen && !isGlobalOnly(p) && isPlainObject(screenOverrides)) {
        const screenValue = getAtPath(screenOverrides, p);
        if (typeof screenValue !== "undefined" && validValue(p, screenValue))
            return screenValue;
    }
    if (isPlainObject(globalOverrides)) {
        const globalValue = getAtPath(globalOverrides, p);
        if (typeof globalValue !== "undefined" && validValue(p, globalValue))
            return globalValue;
    }
    return getAtPath(defaults, p);
}

function applyPreset(curve, preset) {
    switch (String(preset || "material")) {
    case "smooth": return [0.4, 0, 0.2, 1, 1, 1];
    case "snappy": return [0.15, 0.85, 0.3, 1, 1, 1];
    case "linear": return [0, 0, 1, 1, 1, 1];
    default: return curve;
    }
}

function makeRoot(globalLayer, layer, configRoot, sharedAnim) {
    function readConfig(name) {
        const appearance = configRoot ? configRoot.appearance : null;
        return appearance ? appearance[name] : undefined;
    }
    function scaleValue() {
        const raw = Number(readConfig("animScale"));
        return isFinite(raw) ? Math.max(0, raw) : 1;
    }
    function curvePreset() { return String(readConfig("curvePreset") || "material"); }
    function resolveToken(path) {
        const globalRaw = globalLayer ? globalLayer.overrides : null;
        const screenRaw = layer && layer !== globalLayer ? layer.overrides : null;
        return resolveValue(path, globalRaw, screenRaw, true);
    }
    function writeToken(path, value) {
        if (!layer || !validValue(path, value))
            return true;
        if (isGlobalOnly(path) && layer !== globalLayer)
            return true;
        if (String(layer.loadError ?? "").length > 0)
            return true;
        const current = isPlainObject(layer.overrides) ? layer.overrides : {};
        layer.writeOverrides(setAtPath(current, path, value));
        return true;
    }
    function sectionProxy(section) {
        return new Proxy({}, {
            get(target, prop) {
                if (typeof prop !== "string")
                    return undefined;
                if (section === "radii" && prop === "frame")
                    return readConfig("frameRadius");
                if (section === "fonts" && prop === "ui")
                    return readConfig("fontUi");
                if (section === "fonts" && prop === "mono")
                    return readConfig("fontMono");
                return resolveToken(section + "." + prop);
            },
            set(target, prop, value) {
                return typeof prop === "string" ? writeToken(section + "." + prop, value) : true;
            }
        });
    }

    const durationAliases = {
        standardSmall: "small", standardNormal: "normal", standardLarge: "large", standardExtraLarge: "extraLarge",
        standard: "small", emphasized: "normal", hover: "defaultEffects", switchThumb: "fastSpatial"
    };

    function makeAnimProxy() {
        return new Proxy({}, {
            get(target, prop) {
                if (typeof prop !== "string")
                    return undefined;
                if (prop === "scale")
                    return scaleValue();
                if (prop === "curvePreset")
                    return curvePreset();
                if (prop === "applyPreset")
                    return curve => applyPreset(curve, curvePreset());
                const durationKey = Object.prototype.hasOwnProperty.call(durationAliases, prop) ? durationAliases[prop] : prop;
                if (durationKeys.indexOf(durationKey) !== -1) {
                    const base = Number(resolveToken("anim." + durationKey));
                    return Math.round((isFinite(base) ? base : 0) * scaleValue());
                }
                if (prop.length > 5 && prop.slice(-5) === "Curve") {
                    const key = prop.slice(0, -5);
                    if (curveKeys.indexOf(key) !== -1)
                        return applyPreset(resolveToken("anim.curves." + key), curvePreset());
                }
                return undefined;
            },
            set(target, prop, value) { return true; }
        });
    }

    const sections = {};
    return new Proxy({}, {
        get(target, prop) {
            if (typeof prop !== "string")
                return undefined;
            if (prop === "anim") {
                if (sharedAnim)
                    return sharedAnim;
                if (!sections.anim)
                    sections.anim = makeAnimProxy();
                return sections.anim;
            }
            if (prop === "radii" || prop === "spacing" || prop === "fonts") {
                if (!sections[prop])
                    sections[prop] = sectionProxy(prop);
                return sections[prop];
            }
            return undefined;
        },
        set(target, prop, value) { return true; }
    });
}
