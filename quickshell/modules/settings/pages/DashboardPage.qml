import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Dashboard settings: weather location, units and refresh interval, plus
// system resource rings, polling interval, sparklines and bar module toggle.
ColumnLayout {
    id: root

    spacing: 16

    function resetPage(): void {
        Config.dashboard.enabled = Defaults.dashboard.enabled;
        Config.dashboard.openOnHover = Defaults.dashboard.openOnHover;
        Config.dashboard.weather.enabled = Defaults.dashboard.weather.enabled;
        Config.dashboard.weather.city = Defaults.dashboard.weather.city;
        Config.dashboard.weather.lat = Defaults.dashboard.weather.lat;
        Config.dashboard.weather.lon = Defaults.dashboard.weather.lon;
        Config.dashboard.weather.unit = Defaults.dashboard.weather.unit;
        Config.dashboard.weather.refreshMin = Defaults.dashboard.weather.refreshMin;
        Config.dashboard.resources.intervalMs = Defaults.dashboard.resources.intervalMs;
        Config.dashboard.resources.show = Defaults.dashboard.resources.show.slice();
        Config.dashboard.resources.sparklines = Defaults.dashboard.resources.sparklines;
        Config.dashboard.resources.barModule = Defaults.dashboard.resources.barModule;
    }

    function hasMetric(name: string): bool {
        return (Config.dashboard.resources.show ?? []).includes(name);
    }

    function setMetric(name: string, enabled: bool): void {
        const current = Config.dashboard.resources.show ?? [];
        const order = ["cpu", "gpu", "ram"];
        const next = order.filter(metric => metric === name ? enabled : current.includes(metric));
        Config.dashboard.resources.show = next;
    }

    function setCoordinate(field: string, text: string): void {
        const trimmed = String(text ?? "").trim();
        if (trimmed.length === 0) {
            Config.dashboard.weather[field] = null;
            return;
        }
        const value = Number(trimmed);
        if (isFinite(value))
            Config.dashboard.weather[field] = value;
    }

    Card {
        Layout.fillWidth: true
        title: "Dashboard"
        subtitle: "Top-edge dashboard with weather and system resources."

        SettingRow {
            Layout.fillWidth: true
            label: "Enabled"
            description: "Allow opening the dashboard drawer from the top edge or IPC."

            M3Switch {
                checked: Config.dashboard.enabled
                onToggled: checked => Config.dashboard.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Open on hover"
            description: "Open the dashboard when hovering the top frame edge (when the bar is not on top)."

            M3Switch {
                checked: Config.dashboard.openOnHover
                onToggled: checked => Config.dashboard.openOnHover = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Weather"
        subtitle: "Open-Meteo forecast. A city name is resolved once through geocoding and stored as latitude/longitude, or enter coordinates manually."

        SettingRow {
            Layout.fillWidth: true
            label: "Show weather"
            description: "Fetch and display the weather card using Open-Meteo (no API key)."

            M3Switch {
                checked: Config.dashboard.weather.enabled
                onToggled: checked => Config.dashboard.weather.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "City"
            description: "City name to resolve into coordinates."

            SettingTextField {
                implicitWidth: 240
                placeholderText: "e.g. Berlin"
                text: Config.dashboard.weather.city
                onEdited: value => Config.dashboard.weather.city = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Coordinates"
            description: "Latitude and longitude. Edited manually to bypass the city lookup."

            RowLayout {
                spacing: 8

                SettingTextField {
                    implicitWidth: 130
                    placeholderText: "Latitude"
                    text: Config.dashboard.weather.lat === null || Config.dashboard.weather.lat === undefined
                        ? ""
                        : Number(Config.dashboard.weather.lat).toFixed(4)
                    onEdited: value => root.setCoordinate("lat", value)
                }

                SettingTextField {
                    implicitWidth: 130
                    placeholderText: "Longitude"
                    text: Config.dashboard.weather.lon === null || Config.dashboard.weather.lon === undefined
                        ? ""
                        : Number(Config.dashboard.weather.lon).toFixed(4)
                    onEdited: value => root.setCoordinate("lon", value)
                }
            }
        }

        SettingRow {
            Layout.fillWidth: true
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

    Card {
        Layout.fillWidth: true
        title: "System resources"
        subtitle: "CPU, GPU and RAM ring gauges with a 60-second load sparkline. Polling only runs while the dashboard is open or the bar module is on."

        SettingRow {
            Layout.fillWidth: true
            label: "Poll interval"
            description: "How often CPU, RAM and GPU readings are sampled."

            SettingsSlider {
                minimum: 500
                maximum: 10000
                step: 250
                decimals: 0
                suffix: " ms"
                value: Config.dashboard.resources.intervalMs
                sliderWidth: 200
                onMoved: value => Config.dashboard.resources.intervalMs = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "CPU ring"
            description: "CPU load percentage with package temperature."

            M3Switch {
                checked: root.hasMetric("cpu")
                onToggled: checked => root.setMetric("cpu", checked)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "GPU ring"
            description: "NVIDIA GPU utilization, temperature and VRAM used (hidden if nvidia-smi is unavailable)."

            M3Switch {
                checked: root.hasMetric("gpu")
                onToggled: checked => root.setMetric("gpu", checked)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "RAM ring"
            description: "Memory usage with used and total GB."

            M3Switch {
                checked: root.hasMetric("ram")
                onToggled: checked => root.setMetric("ram", checked)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Sparklines"
            description: "Thin 60-second CPU and GPU load history below the rings."

            M3Switch {
                checked: Config.dashboard.resources.sparklines
                onToggled: checked => Config.dashboard.resources.sparklines = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Compact bar module"
            description: "Show CPU and RAM percentages as two small rings on the bar."

            M3Switch {
                checked: Config.dashboard.resources.barModule
                onToggled: checked => Config.dashboard.resources.barModule = checked
            }
        }
    }
}
