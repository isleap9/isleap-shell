.pragma library

// Pure helpers for weather location precedence, unit conversion and hourly
// forecast parsing.

function resolveLocation(weatherLocation, city, lat, lon) {
    const override = String(weatherLocation ?? "").trim();
    if (override.length > 0) {
        const match = override.match(/^(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)$/);
        if (match)
            return { kind: "coords", lat: Number(match[1]), lon: Number(match[2]) };
        return { kind: "city", city: override };
    }
    const latValue = (lat === null || lat === undefined || lat === "") ? null : Number(lat);
    const lonValue = (lon === null || lon === undefined || lon === "") ? null : Number(lon);
    if (latValue !== null && lonValue !== null && isFinite(latValue) && isFinite(lonValue))
        return { kind: "coords", lat: latValue, lon: lonValue };
    const cityValue = String(city ?? "").trim();
    if (cityValue.length > 0)
        return { kind: "city", city: cityValue };
    return { kind: "ip" };
}

function round2(value) {
    return Math.round(value * 100) / 100;
}

function applyUnit(parsed, unit) {
    if (!parsed || unit !== "kelvin")
        return parsed;
    const offset = 273.15;
    const current = parsed.current ? Object.assign({}, parsed.current, {
        temp: round2(Number(parsed.current.temp) + offset),
        feelsLike: round2(Number(parsed.current.feelsLike) + offset)
    }) : parsed.current;
    const daily = Array.isArray(parsed.daily) ? parsed.daily.map(day => Object.assign({}, day, {
        high: round2(Number(day.high) + offset),
        low: round2(Number(day.low) + offset)
    })) : parsed.daily;
    return Object.assign({}, parsed, { current: current, daily: daily });
}

function parseHourly(data, offset) {
    const hourly = data && data.hourly ? data.hourly : null;
    if (!hourly)
        return [];
    const times = hourly.time || [];
    const temps = hourly.temperature_2m || [];
    const codes = hourly.weather_code || [];
    const out = [];
    const count = Math.min(times.length, temps.length);
    for (let i = 0; i < count; i++) {
        out.push({
            time: times[i],
            temp: Number(temps[i]) + (Number(offset) || 0),
            code: Number(codes[i] ?? 0)
        });
    }
    return out;
}
