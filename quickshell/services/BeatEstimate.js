.pragma library

const DEFAULT_BPM = 120;
const MIN_BPM = 60;
const MAX_BPM = 200;
const SILENCE_MS = 2000;
const REFRACTORY_MS = 180;

function initialState() {
    return {
        bpm: DEFAULT_BPM,
        energy: 0,
        energyAvg: 0,
        onsets: [],
        lastOnset: -1,
        lastTime: 0
    };
}

function clampBpm(value) {
    const n = Number(value);
    if (!isFinite(n) || n <= 0)
        return DEFAULT_BPM;
    return Math.max(MIN_BPM, Math.min(MAX_BPM, n));
}

function energyOf(values) {
    if (!Array.isArray(values) || values.length === 0)
        return 0;
    const count = Math.max(1, Math.floor(values.length / 2));
    let sum = 0;
    let samples = 0;
    for (let i = 0; i < count; i++) {
        const raw = values[i];
        if (raw === null || raw === undefined || raw === "")
            continue;
        const value = Number(raw);
        if (!isFinite(value))
            continue;
        sum += Math.max(0, Math.min(1, value));
        samples++;
    }
    return samples > 0 ? sum / samples : 0;
}

function update(state, values, nowMs) {
    const prev = state && typeof state === "object" ? state : initialState();
    let now = Number(nowMs);
    if (!isFinite(now))
        now = Number(prev.lastTime) || 0;
    const lastTime = Number(prev.lastTime) || 0;
    const energy = energyOf(values);
    const prevAvg = Number(prev.energyAvg) || 0;
    const energyAvg = prevAvg > 0 ? prevAvg * 0.9 + energy * 0.1 : energy;
    const prevEnergy = Number(prev.energy) || 0;
    let bpm = clampBpm(prev.bpm);
    let onsets = Array.isArray(prev.onsets) ? prev.onsets.slice() : [];
    let lastOnset = Number(prev.lastOnset);
    if (!isFinite(lastOnset))
        lastOnset = -1;

    const rising = energy > Math.max(0.18, energyAvg * 1.35) && energy - prevEnergy > 0.12;
    if (rising && (lastOnset < 0 || now - lastOnset > REFRACTORY_MS)) {
        if (lastOnset >= 0) {
            const interval = now - lastOnset;
            if (interval >= 250 && interval <= 1000) {
                onsets.push(interval);
                if (onsets.length > 8)
                    onsets.shift();
                const sorted = onsets.slice().sort((a, b) => a - b);
                const median = sorted[Math.floor(sorted.length / 2)];
                const target = clampBpm(60000 / median);
                bpm = bpm + (target - bpm) * 0.5;
            }
        }
        lastOnset = now;
    }

    const silence = lastOnset >= 0
        ? now - lastOnset > SILENCE_MS
        : lastTime > 0 && now - lastTime > SILENCE_MS;
    if (silence) {
        onsets = [];
        lastOnset = -1;
        bpm = DEFAULT_BPM;
    }

    return {
        bpm: clampBpm(bpm),
        energy: energy,
        energyAvg: energyAvg,
        onsets: onsets,
        lastOnset: lastOnset,
        lastTime: now
    };
}
