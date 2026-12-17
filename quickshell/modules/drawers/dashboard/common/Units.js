.pragma library

// Formatting helpers mirroring the reference dashboard defaults: binary data
// units (KiB/MiB/GiB), Celsius sensor temperatures and rounded percentages.

function percentOne(fraction) {
    return Math.round((Number(fraction) || 0) * 100) + "%";
}

function formatSensorTemp(celsius) {
    const value = Number(celsius);
    if (!isFinite(value) || value < 0)
        return "--°C";
    return Math.round(value) + "°C";
}

function scaleBytes(bytes, refBytes) {
    const units = ["B", "KiB", "MiB", "GiB", "TiB"];
    const k = 1024;
    let value = isFinite(bytes) && bytes > 0 ? bytes : 0;
    let ref = isFinite(refBytes) && refBytes > 0 ? refBytes : 0;
    let i = 0;
    while (ref >= k && i < units.length - 1) {
        value /= k;
        ref /= k;
        i++;
    }
    return { value: value, unit: units[i] };
}

function formatBytes(bytes, rate) {
    const s = scaleBytes(bytes, bytes);
    const digits = s.value < 10 && s.unit !== "B" ? 1 : 0;
    return s.value.toFixed(digits) + " " + s.unit + (rate ? "/s" : "");
}

function trimOne(value) {
    const n = Number(value.toFixed(1));
    return String(n);
}

function formatKibUsage(usedBytes, totalBytes) {
    const used = scaleBytes(usedBytes, totalBytes);
    const total = scaleBytes(totalBytes, totalBytes);
    return trimOne(used.value) + " / " + trimOne(total.value) + " " + total.unit;
}
