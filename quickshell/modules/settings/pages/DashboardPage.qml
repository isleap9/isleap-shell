import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "dashboard"
import "../SettingsDefaults.js" as Defaults

// Dashboard settings container: opening/tabs, weather, resources,
// performance widgets and media GIF. Scoped rows edit the active monitor via
// SettingsScope.config in the cards; global-only rows bind Config directly.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        // JsonObject properties cannot be reassigned as plain JS objects, so
        // deep-clone defaults and write every field through global Config in
        // one synchronous batch.
        const defaults = JSON.parse(JSON.stringify(Defaults.dashboard));
        Config.batchUpdate(() => {
            Config.dashboard.enabled = defaults.enabled;
            Config.dashboard.openOnHover = defaults.openOnHover;
            Config.dashboard.showOnHover = defaults.showOnHover;
            Config.dashboard.dragThreshold = defaults.dragThreshold;
            Config.dashboard.mediaUpdateInterval = defaults.mediaUpdateInterval;
            Config.dashboard.showDashboard = defaults.showDashboard;
            Config.dashboard.showMedia = defaults.showMedia;
            Config.dashboard.showPerformance = defaults.showPerformance;
            Config.dashboard.showWeather = defaults.showWeather;
            Config.dashboard.showClockSeconds = defaults.showClockSeconds;
            Config.dashboard.weather.enabled = defaults.weather.enabled;
            Config.dashboard.weather.city = defaults.weather.city;
            Config.dashboard.weather.lat = defaults.weather.lat;
            Config.dashboard.weather.lon = defaults.weather.lon;
            Config.dashboard.weather.unit = defaults.weather.unit;
            Config.dashboard.weather.refreshMin = defaults.weather.refreshMin;
            Config.dashboard.resources.intervalMs = defaults.resources.intervalMs;
            Config.dashboard.resources.show = defaults.resources.show.slice();
            Config.dashboard.resources.sparklines = defaults.resources.sparklines;
            Config.dashboard.resources.barModule = defaults.resources.barModule;
            Config.dashboard.performance.showCpu = defaults.performance.showCpu;
            Config.dashboard.performance.showGpu = defaults.performance.showGpu;
            Config.dashboard.performance.showMemory = defaults.performance.showMemory;
            Config.dashboard.performance.showStorage = defaults.performance.showStorage;
            Config.dashboard.performance.showNetwork = defaults.performance.showNetwork;
            Config.dashboard.performance.showBattery = defaults.performance.showBattery;
            Config.services.weatherLocation = Defaults.services.weatherLocation;
            Config.paths.mediaGif = Defaults.paths.mediaGif;
            Config.general.mediaGifSpeedAdjustment = Defaults.general.mediaGifSpeedAdjustment;
        });
    }

    DashboardGeneralCard {
        Layout.fillWidth: true
    }

    DashboardWeatherCard {
        Layout.fillWidth: true
    }

    DashboardResourcesCard {
        Layout.fillWidth: true
    }

    DashboardPerformanceCard {
        Layout.fillWidth: true
    }

    DashboardMediaCard {
        Layout.fillWidth: true
    }
}
