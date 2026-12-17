pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "Units.js" as Helper

// User-facing unit conversions and formatting, following the clock/unit
// settings in Config.services.
Singleton {
    id: root

    readonly property bool localeTwelveHour: {
        const format = String(Qt.locale().timeFormat(Locale.ShortFormat) || "");
        return format.indexOf("AP") !== -1 || format.indexOf("ap") !== -1;
    }

    readonly property string weatherUnit: Helper.resolveWeatherUnit(Config.services.weatherUnits, Config.dashboard.weather.unit)
    readonly property bool twelveHourClock: Helper.resolveTwelveHour(Config.services.clockFormat, root.localeTwelveHour)

    function toTemperature(celsius, unit): real {
        return Helper.toTemperature(celsius, unit);
    }

    function formatTemp(celsius, unit, compact): string {
        return Helper.formatTemp(celsius, unit, !!compact);
    }

    function formatData(bytes): string {
        return Helper.formatData(bytes, Config.services.dataUnits === "decimal");
    }

    function formatSpeed(bytesPerSec): string {
        return Helper.formatSpeed(bytesPerSec, Config.services.dataUnits === "decimal");
    }

    function formatPercent(fraction): string {
        return Math.round((Number(fraction) || 0) * 100) + "%";
    }

    function clockTime(date): string {
        return Helper.formatClockTime(date, root.twelveHourClock);
    }
}
