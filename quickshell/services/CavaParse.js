.pragma library

// Parses one raw cava output frame ("0;25;100;...") into normalised 0..1
// bar values.

function parseFrame(line, bars) {
    const count = Math.max(0, Number(bars) || 0);
    const out = new Array(count).fill(0);
    const tokens = String(line ?? "").split(";");
    for (let i = 0; i < count; i++) {
        const token = tokens[i];
        if (token === undefined || token === "")
            continue;
        const value = Number(token);
        if (!isFinite(value))
            continue;
        out[i] = Math.max(0, Math.min(1, value / 100));
    }
    return out;
}
