import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Dashboard settings: tabs, clock seconds, weather location/units/refresh,
// main-tab resource rings, polling interval and Performance tab widgets.
ColumnLayout {
    id: root

    spacing: 16

    function resetPage(): void {
        Config.dashboard.enabled = Defaults.dashboard.enabled;
        Config.dashboard.openOnHover = Defaults.dashboard.openOnHover;
        Config.dashboard.showDashboard = Defaults.dashboard.showDashboard;
        Config.dashboard.showMedia = Defaults.dashboard.showMedia;
        Config.dashboard.showPerformance = Defaults.dashboard.showPerformance;
        Config.dashboard.showWeather = Defaults.dashboard.showWeather;
        Config.dashboard.showClockSeconds = Defaults.dashboard.showClockSeconds;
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
        Config.dashboard.performance.showCpu = Defaults.dashboard.performance.showCpu;
        Config.dashboard.performance.showGpu = Defaults.dashboard.performance.showGpu;
        Config.dashboard.performance.showMemory = Defaults.dashboard.performance.showMemory;
        Config.dashboard.performance.showStorage = Defaults.dashboard.performance.showStorage;
        Config.dashboard.performance.showNetwork = Defaults.dashboard.performance.showNetwork;
        Config.dashboard.performance.showBattery = Defaults.dashboard.performance.showBattery;
    }

    function hasMetric(name: string): bool {
        return (Config.dashboard.resources.show ?? []).includes(name);
    }

    function setMetric(name: string, enabled: bool): void {
        const current = Config.dashboard.resources.show ?? [];
        const order = ["cpu", "gpu", "ram", "storage"];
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
        subtitle: "Top-edge tabbed dashboard: Dashboard, Media, Performance and Weather."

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

        SettingRow {
            Layout.fillWidth: true
            label: "Dashboard tab"
            description: "Profile, small weather, folding clock, calendar, resource rings and media mini card."

            M3Switch {
                checked: Config.dashboard.showDashboard
                onToggled: checked => Config.dashboard.showDashboard = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Media tab"
            description: "Cover visualiser, now playing details, seek/transport controls and synced lyrics."

            M3Switch {
                checked: Config.dashboard.showMedia
                onToggled: checked => Config.dashboard.showMedia = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Performance tab"
            description: "CPU/GPU cards, memory, storage, network graph and battery tank."

            M3Switch {
                checked: Config.dashboard.showPerformance
                onToggled: checked => Config.dashboard.showPerformance = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Weather tab"
            description: "Current conditions, sunrise/sunset, humidity, feels like, wind and 7-day forecast."

            M3Switch {
                checked: Config.dashboard.showWeather
                onToggled: checked => Config.dashboard.showWeather = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Clock seconds"
            description: "Show seconds (with dots) on the main tab folding clock."

            M3Switch {
                checked: Config.dashboard.showClockSeconds
                onToggled: checked => Config.dashboard.showClockSeconds = checked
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
        subtitle: "Rings on the main dashboard tab (CPU, GPU, RAM, storage). Storage, network speeds and uptime are sampled only while the dashboard is open."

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
            label: "Storage ring"
            description: "Disk usage for the primary mount (click the disk pill on the Performance tab to switch disks)."

            M3Switch {
                checked: root.hasMetric("storage")
                onToggled: checked => root.setMetric("storage", checked)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Sparklines"
            description: "Show the 60-second CPU/GPU load history on the Performance tab hero cards."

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

    Card {
        Layout.fillWidth: true
        title: "Performance tab widgets"
        subtitle: "Choose which cards appear on the Performance tab. GPU is hidden automatically when nvidia-smi is unavailable; the battery tank only appears on laptops."

        SettingRow {
            Layout.fillWidth: true
            label: "CPU card"
            description: "Usage ring, processor name, temperature and load bar."

            M3Switch {
                checked: Config.dashboard.performance.showCpu
                onToggled: checked => Config.dashboard.performance.showCpu = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "GPU card"
            description: "NVIDIA utilization, model name, temperature and load bar."

            M3Switch {
                checked: Config.dashboard.performance.showGpu
                onToggled: checked => Config.dashboard.performance.showGpu = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Memory card"
            description: "RAM ring with used / total GB."

            M3Switch {
                checked: Config.dashboard.performance.showMemory
                onToggled: checked => Config.dashboard.performance.showMemory = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Storage card"
            description: "Primary disk ring with used / total size and disk selector pill."

            M3Switch {
                checked: Config.dashboard.performance.showStorage
                onToggled: checked => Config.dashboard.performance.showStorage = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Network card"
            description: "Download/upload graph, current speeds and session totals from /proc/net/dev."

            M3Switch {
                checked: Config.dashboard.performance.showNetwork
                onToggled: checked => Config.dashboard.performance.showNetwork = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Battery tank"
            description: "Vertical battery level card on laptops."

            M3Switch {
                checked: Config.dashboard.performance.showBattery
                onToggled: checked => Config.dashboard.performance.showBattery = checked
            }
        }
    }
}
