.pragma library

// Open-Meteo WMO weather code mapping and forecast parsing helpers.

function conditionInfo(code) {
    const c = Number(code) || 0;
    if (c === 0)
        return { text: "Clear sky", icon: "wb_sunny" };
    if (c === 1)
        return { text: "Mainly clear", icon: "partly_cloudy_day" };
    if (c === 2)
        return { text: "Partly cloudy", icon: "partly_cloudy_day" };
    if (c === 3)
        return { text: "Overcast", icon: "cloud" };
    if (c === 45 || c === 48)
        return { text: "Fog", icon: "foggy" };
    if (c >= 51 && c <= 57)
        return { text: "Drizzle", icon: "rainy" };
    if (c >= 61 && c <= 67)
        return { text: "Rain", icon: "rainy" };
    if (c >= 71 && c <= 77)
        return { text: "Snow", icon: "weather_snowy" };
    if (c >= 80 && c <= 82)
        return { text: "Rain showers", icon: "rainy" };
    if (c === 85 || c === 86)
        return { text: "Snow showers", icon: "weather_snowy" };
    if (c >= 95)
        return { text: "Thunderstorm", icon: "thunderstorm" };
    return { text: "Unknown", icon: "cloud" };
}

function parseDateParts(dateString) {
    const parts = String(dateString || "").split("-");
    if (parts.length !== 3)
        return null;
    const date = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
    return isNaN(date.getTime()) ? null : date;
}

function dayLabel(dateString, index) {
    const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    const date = parseDateParts(dateString);
    if (!date)
        return index === 0 ? "Today" : "";
    return index === 0 ? "Today" : days[date.getDay()];
}

function shortDate(dateString) {
    const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    const date = parseDateParts(dateString);
    if (!date)
        return "";
    return months[date.getMonth()] + " " + date.getDate();
}

// Open-Meteo returns sunrise/sunset as local ISO strings
// (e.g. "2026-12-17T07:42"); keep only the HH:MM wall-clock part.
function shortTime(isoString) {
    const text = String(isoString || "");
    const idx = text.indexOf("T");
    if (idx < 0 || text.length < idx + 6)
        return "--:--";
    return text.slice(idx + 1, idx + 6);
}

function buildForecast(data) {
    const cur = data.current || {};
    const code = Number(cur.weather_code ?? 0);
    const info = conditionInfo(code);
    const current = {
        temp: Number(cur.temperature_2m),
        feelsLike: Number(cur.apparent_temperature),
        humidity: Number(cur.relative_humidity_2m),
        windSpeed: Number(cur.wind_speed_10m),
        code: code,
        icon: info.icon,
        text: info.text
    };

    const d = data.daily || {};
    const codes = d.weather_code || [];
    const highs = d.temperature_2m_max || [];
    const lows = d.temperature_2m_min || [];
    const sunrises = d.sunrise || [];
    const sunsets = d.sunset || [];
    const times = d.time || [];
    const daily = [];
    const count = Math.min(7, times.length);
    for (let i = 0; i < count; i++) {
        const dayCode = Number(codes[i] ?? 0);
        const dayInfo = conditionInfo(dayCode);
        daily.push({
            date: times[i],
            day: dayLabel(times[i], i),
            shortDate: shortDate(times[i]),
            code: dayCode,
            icon: dayInfo.icon,
            high: Number(highs[i]),
            low: Number(lows[i]),
            sunrise: shortTime(sunrises[i]),
            sunset: shortTime(sunsets[i])
        });
    }
    return { current: current, daily: daily };
}
