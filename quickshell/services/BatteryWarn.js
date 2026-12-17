.pragma library

// Returns the first configured warning level crossed downward between two
// battery percentages, or null when no threshold was crossed.

function crossedWarnLevel(previous, current, levels) {
    if (!Array.isArray(levels))
        return null;
    const sorted = [...levels]
        .filter(entry => entry && isFinite(Number(entry.level)))
        .sort((a, b) => Number(a.level) - Number(b.level));
    for (const entry of sorted) {
        const level = Number(entry.level);
        if (current <= level && previous > level)
            return entry;
    }
    return null;
}
