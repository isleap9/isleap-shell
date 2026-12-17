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

// Decides whether a charging-state observation should toast. The first
// observation seeds the state without toasting so a laptop booting on
// battery does not show a spurious "Charger unplugged" toast.

function chargingChange(seeded, previousOnBattery, onBattery) {
    if (!seeded)
        return { seeded: true, onBattery: !!onBattery, toast: null };
    if (previousOnBattery === onBattery)
        return { seeded: true, onBattery: !!onBattery, toast: null };
    return { seeded: true, onBattery: !!onBattery, toast: onBattery ? "unplugged" : "plugged" };
}
