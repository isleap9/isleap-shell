pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "WeatherCodes.js" as Codes
import "WeatherHelpers.js" as Helpers
import "WeatherRequests.js" as Requests

// Open-Meteo weather service (no API key). Location precedence: the
// services.weatherLocation override (coords or city), then dashboard weather
// coordinates/city, then IP geolocation. The last successful forecast is
// cached in the state directory so the dashboard stays populated offline.
Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/isleap-shell"
    readonly property string cachePath: root.stateDir + "/weather-cache.json"
    readonly property bool enabled: Config.dashboard.weather.enabled
    readonly property string unit: Units.weatherUnit
    readonly property string tempUnit: root.unit === "fahrenheit" ? "°F" : (root.unit === "kelvin" ? "K" : "°C")
    readonly property string windUnit: root.unit === "fahrenheit" ? "mph" : "km/h"
    readonly property var locationMode: Helpers.resolveLocation(
        Config.services.weatherLocation, Config.dashboard.weather.city,
        Config.dashboard.weather.lat, Config.dashboard.weather.lon
    )
    readonly property var _activeCoords: {
        const mode = root.locationMode;
        if (mode.kind === "coords")
            return { lat: mode.lat, lon: mode.lon };
        if (root.overrideCoords && ((mode.kind === "city" && root.overrideKey === "city:" + mode.city) || (mode.kind === "ip" && root.overrideKey === "ip")))
            return root.overrideCoords;
        return null;
    }
    readonly property var latValue: root._activeCoords ? root._activeCoords.lat : null; readonly property var lonValue: root._activeCoords ? root._activeCoords.lon : null
    readonly property bool hasLocation: root.latValue !== null && root.lonValue !== null
    readonly property string cityLabel: root.placeName.length > 0
        ? root.placeName
        : (root.locationMode.kind === "city" ? root.locationMode.city : (Config.dashboard.weather.city || "Weather"))

    property var overrideCoords: null; property string overrideKey: ""; property bool ipPending: false
    property double ipBlockedUntil: 0; property string lastLocationKey: ""; property string lastUnit: ""
    property string lastConfigCity: ""; property bool dashboardActive: false; property bool loading: false
    property string error: ""; property double updatedAt: 0; property string cachedUnit: ""
    property string placeName: ""; property var current: null; property var daily: []; property var hourlyForecast: []
    property bool geocoding: false; property string pendingCity: ""; property int geocodeSeq: 0; property int ipSeq: 0
    property bool fetching: false; property bool fetchQueued: false; property bool suppressCoordFetch: false
    onDashboardActiveChanged: if (root.dashboardActive) root.ensureFresh(false)
    function locationKey(): string { return Helpers.locationKeyFor(root.locationMode); }

    function cancelGeocode(): void {
        geocodeDebounce.stop(); root.geocodeSeq++; root.geocoding = false; root.pendingCity = "";
    }
    function cancelIpLookup(): void { root.ipSeq++; root.ipPending = false; }
    function clearWeatherData(): void {
        root.overrideCoords = null; root.overrideKey = ""; root.placeName = ""; root.updatedAt = 0;
        root.error = ""; root.current = null; root.daily = []; root.hourlyForecast = []; root.cachedUnit = "";
    }

    function handleLocationChanged(force: bool): void {
        const key = root.locationKey();
        if (!force && key === root.lastLocationKey)
            return;
        root.lastLocationKey = key;
        if (root.suppressCoordFetch)
            return;
        root.cancelGeocode();
        const mode = root.locationMode;
        if (mode.kind !== "ip")
            root.cancelIpLookup();
        root.clearWeatherData();
        if (mode.kind === "city")
            root.requestGeocode(mode.city);
        else if (mode.kind === "ip")
            root.requestIpLocation();
        else
            root.ensureFresh(true);
    }

    function handleUnitChanged(): void {
        if (root.unit === root.lastUnit)
            return;
        root.lastUnit = root.unit;
        root.cachedUnit = ""; root.updatedAt = 0;
        root.ensureFresh(true);
    }

    function handleConfigCityChanged(): void {
        const city = String(Config.dashboard.weather.city || "").trim();
        if (city === root.lastConfigCity)
            return;
        root.lastConfigCity = city;
        if (String(Config.services.weatherLocation || "").trim().length > 0)
            return;
        root.cancelGeocode();
        root.clearWeatherData();
        if (city.length > 0)
            root.requestGeocode(city);
        else
            root.handleLocationChanged(true);
    }

    function ensureFresh(force: bool): void {
        if (!root.enabled || root.geocoding)
            return;
        if (!root.hasLocation) {
            const mode = root.locationMode;
            if (mode.kind === "city")
                root.requestGeocode(mode.city);
            else if (mode.kind === "ip")
                root.requestIpLocation();
            return;
        }
        const maxAge = Math.max(1, Config.dashboard.weather.refreshMin || 30) * 60000;
        const stale = root.current === null || root.updatedAt <= 0
            || Date.now() - root.updatedAt > maxAge || root.cachedUnit !== root.unit;
        if (force || stale)
            root.fetchForecast();
    }

    function requestGeocode(city: string): void {
        const name = String(city || "").trim();
        root.pendingCity = name;
        if (name.length === 0) {
            geocodeDebounce.stop();
            return;
        }
        if (root.geocoding) {
            root.geocodeSeq++; root.geocoding = false;
        }
        geocodeDebounce.restart();
    }

    function runGeocode(): void {
        const name = root.pendingCity;
        if (!name || root.geocoding)
            return;
        root.geocoding = true;
        const seq = ++root.geocodeSeq;
        Requests.requestGeocode(name, hit => {
            if (seq !== root.geocodeSeq)
                return;
            root.geocoding = false;
            if (hit) {
                const action = Helpers.geocodeAction(Config.services.weatherLocation, root.locationMode.kind, root.locationMode.city, name);
                if (action === "override") {
                    root.overrideCoords = { lat: hit.lat, lon: hit.lon };
                    root.overrideKey = "city:" + name;
                    root.lastLocationKey = root.locationKey();
                } else {
                    root.suppressCoordFetch = true;
                    Config.dashboard.weather.lat = hit.lat;
                    Config.dashboard.weather.lon = hit.lon;
                    root.suppressCoordFetch = false;
                    root.lastLocationKey = "coords:" + hit.lat + "," + hit.lon;
                }
                root.placeName = hit.name + (hit.country ? ", " + hit.country : "");
                root.updatedAt = 0; root.error = "";
                root.ensureFresh(true);
            } else {
                root.error = "Location lookup failed";
            }
            if (root.pendingCity.length > 0 && root.pendingCity !== name)
                geocodeDebounce.restart();
        });
    }

    function requestIpLocation(): void {
        if (root.ipPending || Date.now() < root.ipBlockedUntil)
            return;
        root.ipPending = true;
        const seq = ++root.ipSeq;
        Requests.requestIpLocation(result => {
            if (seq !== root.ipSeq)
                return;
            root.ipPending = false;
            if (!result)
                return;
            if (result.rateLimited) {
                root.ipBlockedUntil = Date.now() + (result.ttl + 1) * 1000;
                return;
            }
            root.overrideCoords = { lat: result.lat, lon: result.lon };
            root.overrideKey = "ip"; root.placeName = result.city; root.updatedAt = 0; root.error = "";
            root.ensureFresh(true);
        });
    }

    function fetchForecast(): void {
        const lat = root.latValue;
        const lon = root.lonValue;
        if (!root.enabled || lat === null || lon === null)
            return;
        if (root.fetching) {
            root.fetchQueued = true;
            return;
        }
        root.fetching = true;
        root.loading = true;
        Requests.request(Helpers.buildForecastUrl(lat, lon, root.unit), result => {
            root.fetching = false;
            root.loading = false;
            if (result.ok && result.data) {
                try {
                    const adjusted = Helpers.applyUnit(Codes.buildForecast(result.data), root.unit);
                    root.current = adjusted.current;
                    root.daily = adjusted.daily;
                    root.hourlyForecast = Helpers.parseHourly(result.data, root.unit === "kelvin" ? 273.15 : 0);
                    root.updatedAt = Date.now();
                    root.cachedUnit = root.unit;
                    root.error = "";
                    root.saveCache();
                } catch (error) {
                    root.error = "Bad weather response";
                }
            } else {
                root.error = root.current ? "Offline — showing cached forecast" : "Weather unavailable offline";
            }
            if (root.fetchQueued) {
                root.fetchQueued = false;
                root.fetchForecast();
            }
        });
    }

    function loadCache(): void {
        let raw = "";
        try { raw = String(cacheFile.text() || ""); } catch (error) { return; }
        if (raw.length === 0)
            return;
        try {
            const restored = Helpers.restoreCache(JSON.parse(raw), root.locationMode,
                String(Config.services.weatherLocation || "").trim().length > 0, root.latValue, root.lonValue);
            if (restored) Object.assign(root, restored);
        } catch (error) { /* ignore corrupt cache */ }
    }

    function saveCache(): void {
        cacheFile.setText(JSON.stringify(Helpers.buildCachePayload({
            mode: root.locationMode, placeName: root.placeName, unit: root.unit, updatedAt: root.updatedAt,
            current: root.current, daily: root.daily, hourlyForecast: root.hourlyForecast,
            lat: root.latValue, lon: root.lonValue
        })));
    }

    Component.onCompleted: {
        mkdirProc.running = true;
        root.lastUnit = root.unit; root.lastLocationKey = root.locationKey();
        root.lastConfigCity = String(Config.dashboard.weather.city || "").trim();
        root.loadCache();
        if (root.locationMode.kind === "ip")
            root.hasLocation ? root.ensureFresh(false) : root.requestIpLocation();
        else if (root.hasLocation)
            root.ensureFresh(false);
        else if (root.locationMode.kind === "city")
            root.requestGeocode(root.locationMode.city);
    }

    Connections {
        target: Config.services
        function onWeatherLocationChanged(): void { root.handleLocationChanged(false); }
        function onWeatherUnitsChanged(): void { root.handleUnitChanged(); }
    }
    Connections {
        target: Config.dashboard.weather
        function onCityChanged(): void { root.handleConfigCityChanged(); }
        function onLatChanged(): void { if (!root.suppressCoordFetch) root.handleLocationChanged(false); }
        function onLonChanged(): void { if (!root.suppressCoordFetch) root.handleLocationChanged(false); }
        function onUnitChanged(): void { root.handleUnitChanged(); }
        function onEnabledChanged(): void { if (root.enabled) root.ensureFresh(false); else root.loading = false; }
    }
    Timer { id: geocodeDebounce; interval: 600; repeat: false; onTriggered: root.runGeocode() }
    Timer {
        interval: Math.max(1, Config.dashboard.weather.refreshMin || 30) * 60000
        repeat: true; running: root.enabled && root.hasLocation
        onTriggered: root.ensureFresh(false)
    }
    Process { id: mkdirProc; command: ["mkdir", "-p", root.stateDir] }
    FileView { id: cacheFile; path: root.cachePath; blockLoading: true; printErrors: false }
}
