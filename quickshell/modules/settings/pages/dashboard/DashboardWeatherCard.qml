import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Global weather location, units and refresh settings plus the global
// services.weatherLocation override. Every row binds Config directly so
// monitor scope locks it as global-only.
Card {
    id: root

    function formatCoordinate(value): string {
        if (value === null || value === undefined || value === "")
            return "";
        const number = Number(value);
        return isFinite(number) ? number.toFixed(4) : "";
    }

    function setCoordinate(field: string, text: string): void {
        if (field !== "lat" && field !== "lon")
            return;
        const trimmed = String(text ?? "").trim();
        if (trimmed.length === 0) {
            Config.dashboard.weather[field] = null;
            return;
        }
        const value = Number(trimmed);
        if (isFinite(value))
            Config.dashboard.weather[field] = value;
    }

    title: "Weather"
    subtitle: "Global Open-Meteo forecast. A city name is resolved once through geocoding and stored as latitude/longitude, or enter coordinates manually."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.weather.enabled"
        label: "Show weather"
        description: "Fetch and display the weather card using Open-Meteo (no API key)."

        M3Switch {
            checked: Config.dashboard.weather.enabled
            onToggled: checked => Config.dashboard.weather.enabled = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.weather.city"
        label: "City"
        description: "City name to resolve into coordinates."

        SettingTextField {
            implicitWidth: 240
            maximumLength: 128
            placeholderText: "e.g. Berlin"
            text: Config.dashboard.weather.city
            onEdited: value => Config.dashboard.weather.city = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "services.weatherLocation"
        label: "Location override"
        description: "Takes precedence over the dashboard city and coordinates. Accepts a city name or latitude,longitude; leave empty to fall back to the dashboard location."

        SettingTextField {
            implicitWidth: 240
            maximumLength: 256
            placeholderText: "e.g. Berlin or 52.52,13.40"
            text: Config.services.weatherLocation
            onEdited: value => Config.services.weatherLocation = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.weather.lat"
        label: "Latitude"
        description: "Latitude for the dashboard weather location. Edited manually to bypass the city lookup."

        SettingTextField {
            implicitWidth: 160
            placeholderText: "Latitude"
            text: root.formatCoordinate(Config.dashboard.weather.lat)
            onEdited: value => root.setCoordinate("lat", value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.weather.lon"
        label: "Longitude"
        description: "Longitude for the dashboard weather location."

        SettingTextField {
            implicitWidth: 160
            placeholderText: "Longitude"
            text: root.formatCoordinate(Config.dashboard.weather.lon)
            onEdited: value => root.setCoordinate("lon", value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.weather.unit"
        label: "Units"
        description: "Celsius/millimetres or Fahrenheit/miles per hour."

        Segmented {
            options: [
                { value: "metric", label: "Metric" },
                { value: "imperial", label: "Imperial" }
            ]
            value: Config.dashboard.weather.unit
            onSelected: value => Config.dashboard.weather.unit = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.weather.refreshMin"
        label: "Refresh interval"
        description: "How often the forecast is refreshed, and when opening a stale dashboard."

        SettingsSlider {
            minimum: 5
            maximum: 180
            step: 5
            decimals: 0
            suffix: " min"
            value: Config.dashboard.weather.refreshMin
            sliderWidth: 200
            onMoved: value => Config.dashboard.weather.refreshMin = Math.round(value)
        }
    }
}
