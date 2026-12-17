.pragma library

// Pure unit conversion and formatting helpers used by the Units singleton
// and by weather/network services.

function resolveWeatherUnit(weatherUnits, legacyUnit) {
    const value = String(weatherUnits || "auto").toLowerCase();
    if (value === "celsius" || value === "fahrenheit" || value === "kelvin")
        return value;
    if (value === "metric")
        return "celsius";
    if (value === "imperial")
        return "fahrenheit";
    if (value === "auto")
        return String(legacyUnit || "metric").toLowerCase() === "imperial" ? "fahrenheit" : "celsius";
    return "celsius";
}

function toTemperature(celsius, unit) {
    const value = Number(celsius);
    if (!isFinite(value))
        return NaN;
    if (unit === "fahrenheit")
        return value * 9 / 5 + 32;
    if (unit === "kelvin")
        return value + 273.15;
    return value;
}

function formatTemp(celsius, unit, compact = false) {
    const value = Math.round(toTemperature(celsius, unit));
    if (unit === "fahrenheit")
        return value + (compact ? "°" : "°F");
    if (unit === "kelvin")
        return value + " K";
    return value + (compact ? "°" : "°C");
}

function formatData(bytes, decimal = false) {
    const value = Number(bytes);
    if (!isFinite(value) || value < 0)
        return "--";
    const base = decimal ? 1000 : 1024;
    const units = decimal
        ? ["B", "KB", "MB", "GB", "TB"]
        : ["B", "KiB", "MiB", "GiB", "TiB"];
    if (value < base)
        return Math.round(value) + " B";
    let scaled = value;
    let index = 0;
    while (scaled >= base && index < units.length - 1) {
        scaled /= base;
        index++;
    }
    return scaled.toFixed(1) + " " + units[index];
}

function formatSpeed(bytesPerSec, decimal = false) {
    return formatData(bytesPerSec, decimal) + "/s";
}

function resolveTwelveHour(clockFormat, localeIsTwelve) {
    const value = String(clockFormat || "auto");
    if (value === "twelveHour" || value === "12h")
        return true;
    if (value === "twentyFourHour" || value === "24h")
        return false;
    return !!localeIsTwelve;
}

function formatClockTime(date, twelveHour, withSeconds = false) {
    const d = date instanceof Date ? date : new Date(date);
    const hours = d.getHours();
    const mm = String(d.getMinutes()).padStart(2, "0");
    const ss = String(d.getSeconds()).padStart(2, "0");
    if (twelveHour) {
        const h12 = hours % 12 || 12;
        return h12 + ":" + mm + (withSeconds ? ":" + ss : "") + " " + (hours < 12 ? "AM" : "PM");
    }
    return String(hours).padStart(2, "0") + ":" + mm + (withSeconds ? ":" + ss : "");
}
