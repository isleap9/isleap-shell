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

function dayLabel(dateString, index) {
    const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    const parts = String(dateString || "").split("-");
    if (parts.length !== 3)
        return index === 0 ? "Today" : "";
    const date = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
    if (isNaN(date.getTime()))
        return index === 0 ? "Today" : "";
    return index === 0 ? "Today" : days[date.getDay()];
}

function buildForecast(data) {
    const cur = data.current || {};
    const code = Number(cur.weather_code ?? 0);
    const info = conditionInfo(code);
    const current = {
        temp: Number(cur.temperature_2m),
        feelsLike: Number(cur.apparent_temperature),
        code: code,
        icon: info.icon,
        text: info.text
    };

    const d = data.daily || {};
    const codes = d.weather_code || [];
    const highs = d.temperature_2m_max || [];
    const lows = d.temperature_2m_min || [];
    const times = d.time || [];
    const daily = [];
    const count = Math.min(5, times.length);
    for (let i = 0; i < count; i++) {
        const dayCode = Number(codes[i] ?? 0);
        const dayInfo = conditionInfo(dayCode);
        daily.push({
            date: times[i],
            day: dayLabel(times[i], i),
            code: dayCode,
            icon: dayInfo.icon,
            high: Number(highs[i]),
            low: Number(lows[i])
        });
    }
    return { current: current, daily: daily };
}
