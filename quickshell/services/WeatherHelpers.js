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

function geocodeAction(weatherLocation, modeKind, modeCity, name) {
    const overrideActive = String(weatherLocation ?? "").trim().length > 0;
    if (overrideActive && modeKind === "city" && modeCity === name)
        return "override";
    return "config";
}

function hasCoords(coords) {
    return !!coords && isFinite(Number(coords.lat)) && isFinite(Number(coords.lon));
}

function cacheMatchesLocation(data, modeKind, modeCity, lat, lon) {
    if (!data || data.schema !== 4 || data.locationKind !== modeKind)
        return false;
    if (modeKind === "ip")
        return hasCoords(data.coords);
    if (modeKind === "coords")
        return hasCoords(data.coords) && lat !== null && lat !== undefined && lon !== null && lon !== undefined
            && Math.abs(Number(data.coords.lat) - Number(lat)) < 1e-4
            && Math.abs(Number(data.coords.lon) - Number(lon)) < 1e-4;
    if (modeKind === "city")
        return hasCoords(data.coords) && String(data.locationName || "") === String(modeCity || "");
    return false;
}

function buildForecastUrl(lat, lon, unit) {
    let url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat
        + "&longitude=" + lon
        + "&current=temperature_2m,apparent_temperature,weather_code,relative_humidity_2m,wind_speed_10m"
        + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset"
        + "&hourly=temperature_2m,weather_code"
        + "&timezone=auto&forecast_days=7";
    if (unit === "fahrenheit")
        url += "&temperature_unit=fahrenheit&wind_speed_unit=mph";
    return url;
}

function locationKeyFor(mode) {
    if (mode.kind === "coords")
        return "coords:" + mode.lat + "," + mode.lon;
    if (mode.kind === "city")
        return "city:" + mode.city;
    return "ip";
}

function buildCachePayload(state) {
    return {
        schema: 4,
        locationKind: state.mode.kind,
        locationName: state.mode.kind === "city" ? state.mode.city : "",
        placeName: state.placeName,
        unit: state.unit,
        updatedAt: state.updatedAt,
        current: state.current,
        daily: state.daily,
        hourly: state.hourlyForecast,
        coords: (state.lat !== null && state.lon !== null) ? { lat: state.lat, lon: state.lon } : null
    };
}

function restoreCache(data, mode, overrideActive, lat, lon) {
    if (!cacheMatchesLocation(data, mode.kind, mode.kind === "city" ? mode.city : "", lat, lon))
        return null;
    if (!data.current || !Array.isArray(data.daily))
        return null;
    const result = {
        overrideCoords: null,
        overrideKey: "",
        current: data.current,
        daily: data.daily,
        hourlyForecast: Array.isArray(data.hourly) ? data.hourly : [],
        updatedAt: Number(data.updatedAt) || 0,
        placeName: data.placeName || "",
        cachedUnit: data.unit || ""
    };
    if (mode.kind === "ip" || (mode.kind === "city" && overrideActive)) {
        result.overrideCoords = { lat: Number(data.coords.lat), lon: Number(data.coords.lon) };
        result.overrideKey = mode.kind === "ip" ? "ip" : "city:" + mode.city;
    }
    return result;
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
