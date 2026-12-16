.pragma library

// Pure helpers for the monitor settings service (Displays.qml). Kept in a JS
// library so Displays.qml stays focused on process/file/timer orchestration.

function clone(o) {
    if (o === undefined || o === null) return {};
    return JSON.parse(JSON.stringify(o));
}

function monitorFor(monitors, name) {
    for (const m of monitors || []) if (m.name === name) return m;
    return null;
}

function desiredFor(desired, name) {
    const d = desired ? desired[name] : null;
    return d ? d : {};
}

function seedDefaults() {
    return {
        mode: "", position: "0x0", scale: 1, transform: 0, vrr: 0,
        disabled: false, mirror: "", bitdepth: 8, cm: "srgb", icc: "",
        sdrbrightness: 1, sdrsaturation: 1
    };
}

function parseAvailable(s) {
    const at = String(s).split("@");
    const wh = at[0].split("x");
    return {
        w: parseInt(wh[0]),
        h: parseInt(wh[1]),
        rate: at.length > 1 ? Number(at[1].replace("Hz", "")) : 0
    };
}

function fmtRate(r) {
    const n = Number(r);
    if (!isFinite(n)) return String(r);
    return String(Number(n.toFixed(2)));
}

function fmtNum(n) {
    const v = Number(n);
    if (!isFinite(v)) return "1";
    return String(Number(v.toFixed(3)));
}

function seedMode(m) {
    let best = "";
    let bestDiff = 1000000;
    const modes = m.availableModes ? m.availableModes : [];
    for (const s of modes) {
        const p = parseAvailable(s);
        if (p.w !== m.width || p.h !== m.height) continue;
        const diff = Math.abs(p.rate - m.refreshRate);
        if (diff < bestDiff) {
            bestDiff = diff;
            best = p.w + "x" + p.h + "@" + fmtRate(p.rate);
        }
    }
    if (best === "") best = m.width + "x" + m.height + "@" + fmtRate(m.refreshRate);
    return best;
}

function seed(m) {
    const d = seedDefaults();
    d.mode = seedMode(m);
    d.position = String(m.x) + "x" + String(m.y);
    d.scale = m.scale ? m.scale : 1;
    d.transform = m.transform ? m.transform : 0;
    d.vrr = m.vrr ? 1 : 0;
    d.disabled = m.disabled === true;
    d.mirror = m.mirrorOf && m.mirrorOf !== "none" ? m.mirrorOf : "";
    d.cm = m.colorManagementPreset ? m.colorManagementPreset : "srgb";
    d.sdrbrightness = m.sdrBrightness ? m.sdrBrightness : 1;
    d.sdrsaturation = m.sdrSaturation ? m.sdrSaturation : 1;
    return d;
}

function modeRes(mode) {
    if (!mode) return null;
    const at = String(mode).split("@");
    const wh = at[0].split("x");
    if (wh.length !== 2) return null;
    const w = parseInt(wh[0]);
    const h = parseInt(wh[1]);
    if (!isFinite(w) || !isFinite(h) || w <= 0 || h <= 0) return null;
    return { w: w, h: h };
}

function modeRate(mode) {
    if (!mode) return "";
    const at = String(mode).split("@");
    return at.length > 1 ? at[1] : "";
}

function areaOf(wh) {
    const p = String(wh).split("x");
    return Number(p[0]) * Number(p[1]);
}

function uniqueResolutions(m) {
    const seen = {};
    const out = [];
    const modes = m && m.availableModes ? m.availableModes : [];
    for (const s of modes) {
        const wh = s.split("@")[0];
        if (!seen[wh]) {
            seen[wh] = true;
            out.push(wh);
        }
    }
    out.sort((a, b) => areaOf(b) - areaOf(a));
    return out;
}

function ratesFor(m, res) {
    const seen = {};
    const out = [];
    const modes = m && m.availableModes ? m.availableModes : [];
    for (const s of modes) {
        const parts = s.split("@");
        if (parts[0] !== res || parts.length < 2) continue;
        const r = fmtRate(parts[1].replace("Hz", ""));
        if (!seen[r]) {
            seen[r] = true;
            out.push(r);
        }
    }
    out.sort((a, b) => Number(b) - Number(a));
    return out;
}

function cleanly(px, scale) {
    const v = px / scale;
    return Math.abs(v - Math.round(v)) < 0.000001;
}

function validateScale(name, desired, monitors) {
    const d = desired ? desired[name] : null;
    if (!d || d.disabled === true) return "";
    const m = monitorFor(monitors, name);
    const r = modeRes(d.mode);
    const w = r ? r.w : (m ? m.width : 0);
    const h = r ? r.h : (m ? m.height : 0);
    const s = Number(d.scale) > 0 ? Number(d.scale) : 1;
    if (w > 0 && (!cleanly(w, s) || !cleanly(h, s)))
        return "Scale " + fmtNum(s) + " leaves fractional pixels — valid scales divide the resolution cleanly (use 1, 1.25, 1.5, 2…)";
    return "";
}

function parsePosition(pos) {
    if (!pos) return null;
    const s = String(pos);
    if (s.indexOf("auto") === 0) return null;
    const p = s.split("x");
    if (p.length !== 2) return null;
    const x = parseInt(p[0]);
    const y = parseInt(p[1]);
    if (!isFinite(x) || !isFinite(y)) return null;
    return { x: x, y: y };
}

function logicalSize(d, m) {
    const r = modeRes(d.mode);
    let w = r ? r.w : (m ? m.width : 0);
    let h = r ? r.h : (m ? m.height : 0);
    const s = Number(d.scale) > 0 ? Number(d.scale) : 1;
    let lw = w / s;
    let lh = h / s;
    const t = Number(d.transform) ? Number(d.transform) : 0;
    if (t % 4 === 1 || t % 4 === 3) { const tmp = lw; lw = lh; lh = tmp; }
    return { w: lw, h: lh };
}

function rectOf(name, desired, monitors) {
    const d = desired ? desired[name] : null;
    if (!d || d.disabled === true) return null;
    const pos = parsePosition(d.position);
    if (!pos) return null;
    const size = logicalSize(d, monitorFor(monitors, name));
    if (size.w <= 0 || size.h <= 0) return null;
    return { x: pos.x, y: pos.y, w: size.w, h: size.h };
}

function overlaps(a, b) {
    return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
}

function validateOverlap(name, desired, monitors) {
    const a = rectOf(name, desired, monitors);
    if (!a) return "";
    for (const m of monitors || []) {
        const other = m.name;
        if (other === name) continue;
        const b = rectOf(other, desired, monitors);
        if (!b) continue;
        if (overlaps(a, b)) return name + " and " + other + " overlap — adjust position";
    }
    return "";
}

function liveSize(m) {
    const s = Number(m.scale) > 0 ? Number(m.scale) : 1;
    let w = Number(m.width) / s;
    let h = Number(m.height) / s;
    const t = Number(m.transform) ? Number(m.transform) : 0;
    if (t % 4 === 1 || t % 4 === 3) { const tmp = w; w = h; h = tmp; }
    return { w: w, h: h };
}

function overlapsAt(name, x, y, monitors) {
    const m = monitorFor(monitors, name);
    if (!m) return "";
    const size = liveSize(m);
    const a = { x: x, y: y, w: size.w, h: size.h };
    for (const other of monitors || []) {
        if (other.name === name || other.disabled === true) continue;
        const s = liveSize(other);
        if (overlaps(a, { x: other.x, y: other.y, w: s.w, h: s.h })) return other.name;
    }
    return "";
}

function validate(name, desired, monitors) {
    const scale = validateScale(name, desired, monitors);
    if (scale !== "") return scale;
    return validateOverlap(name, desired, monitors);
}

function liveEnabledCount(monitors, desired) {
    let enabled = 0;
    for (const m of monitors || []) {
        const d = desired ? desired[m.name] : null;
        if (!d || d.disabled !== true) enabled++;
    }
    return enabled;
}

function validateAll(desired, monitors) {
    if (liveEnabledCount(monitors, desired) === 0) return "You can't disable the only monitor";
    for (const m of monitors || []) {
        const problem = validate(m.name, desired, monitors);
        if (problem !== "") return problem;
    }
    return "";
}

// Preserve extra Hyprland options (e.g. the NVIDIA supports_hdr workaround)
// that hyprctl doesn't report back in its JSON state.
function existingExtras(existingText, name) {
    const out = {};
    if (!existingText) return out;
    for (const line of String(existingText).split("\n")) {
        if (line.indexOf('output = "' + name + '"') === -1) continue;
        const re = /(supports_hdr|supports_wide_color)\s*=\s*(-?\d+(?:\.\d+)?)/g;
        let m;
        while ((m = re.exec(line)) !== null) out[m[1]] = m[2];
    }
    return out;
}

function buildLua(desired, existingText) {
    const names = Object.keys(desired || {}).sort();
    const rows = [];
    for (const n of names) {
        const d = desired[n] ? desired[n] : seedDefaults();
        if (d.disabled === true) {
            rows.push(['output = "' + n + '"', "disabled = true"]);
            continue;
        }
        const t = [];
        t.push('output = "' + n + '"');
        t.push('mode = "' + String(d.mode) + '"');
        t.push('position = "' + String(d.position) + '"');
        t.push("scale = " + fmtNum(d.scale));
        if (Number(d.transform) !== 0) t.push("transform = " + Math.round(Number(d.transform)));
        if (Number(d.vrr) !== 0) t.push("vrr = " + Math.round(Number(d.vrr)));
        if (d.mirror && d.mirror !== "none") t.push('mirror = "' + d.mirror + '"');
        if (Number(d.bitdepth) !== 8 && d.bitdepth !== undefined) t.push("bitdepth = " + Math.round(Number(d.bitdepth)));
        if (d.cm && d.cm !== "srgb") t.push('cm = "' + d.cm + '"');
        if (d.icc) t.push('icc = "' + d.icc + '"');
        if (d.cm === "hdr" || d.cm === "hdredid") {
            if (Number(d.sdrbrightness) !== 1) t.push("sdrbrightness = " + fmtNum(d.sdrbrightness));
            if (Number(d.sdrsaturation) !== 1) t.push("sdrsaturation = " + fmtNum(d.sdrsaturation));
        }
        const extras = existingExtras(existingText, n);
        for (const key of Object.keys(extras)) t.push(key + " = " + extras[key]);
        rows.push(t);
    }

    const widths = [];
    for (const t of rows)
        for (let i = 0; i < t.length; i++)
            widths[i] = Math.max(widths[i] ? widths[i] : 0, t[i].length);

    const lines = [];
    for (const t of rows) {
        const parts = [];
        for (let i = 0; i < t.length; i++) {
            if (i === t.length - 1) parts.push(t[i]);
            else parts.push(t[i] + "," + " ".repeat(Math.max(1, widths[i] - t[i].length + 1)));
        }
        lines.push("hl.monitor({ " + parts.join("") + " })");
    }

    const header = "-- Managed by Quickshell display settings — manual edits will be overwritten on Apply (check these in the settings app)";
    return header + "\n\n" + lines.join("\n") + "\n";
}
