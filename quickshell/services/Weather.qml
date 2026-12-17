pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "WeatherCodes.js" as Codes

// Open-Meteo weather service (no API key). Resolves a city name once through
// Open-Meteo's geocoding API and stores lat/lon in Config.dashboard.weather.
// The last successful forecast is cached in the state directory so the
// dashboard card stays populated when offline.
Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/isleap-shell"
    readonly property string cachePath: root.stateDir + "/weather-cache.json"
    readonly property bool enabled: Config.dashboard.weather.enabled
    readonly property string unit: Config.dashboard.weather.unit === "imperial" ? "imperial" : "metric"
    readonly property string tempUnit: root.unit === "imperial" ? "°F" : "°C"
    readonly property string windUnit: root.unit === "imperial" ? "mph" : "km/h"

    readonly property var latValue: {
        const value = Config.dashboard.weather.lat;
        if (value === null || value === undefined || value === "")
            return null;
        const n = Number(value);
        return isFinite(n) ? n : null;
    }
    readonly property var lonValue: {
        const value = Config.dashboard.weather.lon;
        if (value === null || value === undefined || value === "")
            return null;
        const n = Number(value);
        return isFinite(n) ? n : null;
    }
    readonly property bool hasLocation: root.latValue !== null && root.lonValue !== null
    readonly property string cityLabel: root.placeName.length > 0
        ? root.placeName
        : (Config.dashboard.weather.city || "Weather")

    property bool dashboardActive: false
    property bool loading: false
    property string error: ""
    property double updatedAt: 0
    property string cachedUnit: ""
    property string placeName: ""
    property var current: null
    property var daily: []

    property bool geocoding: false
    property string pendingCity: ""
    property int geocodeSeq: 0
    property var geocodeXhr: null

    property bool fetching: false
    property bool fetchQueued: false
    property bool suppressCoordFetch: false

    // Last values seen from Config, so config file reloads that re-emit the
    // same values never trigger duplicate geocoding or forecast requests.
    property string lastSeenCity: ""
    property var lastSeenLat: null
    property var lastSeenLon: null
    property string lastSeenUnit: ""

    Component.onCompleted: {
        mkdirProc.running = true;
        root.lastSeenCity = String(Config.dashboard.weather.city || "").trim();
        root.lastSeenLat = root.latValue;
        root.lastSeenLon = root.lonValue;
        root.lastSeenUnit = root.unit;
        if (root.lastSeenCity.length > 0 || root.hasLocation)
            root.loadCache();
        if (root.lastSeenCity.length > 0 && !root.hasLocation)
            root.requestGeocode(root.lastSeenCity);
    }

    onDashboardActiveChanged: {
        if (root.dashboardActive)
            root.ensureFresh(false);
    }

    Connections {
        target: Config.dashboard.weather

        function onCityChanged() {
            const city = String(Config.dashboard.weather.city || "").trim();
            if (city === root.lastSeenCity)
                return;
            root.lastSeenCity = city;
            root.placeName = "";
            root.requestGeocode(city);
        }
        function onLatChanged() { root.onCoordsChanged(); }
        function onLonChanged() { root.onCoordsChanged(); }
        function onUnitChanged() {
            if (root.unit === root.lastSeenUnit)
                return;
            root.lastSeenUnit = root.unit;
            root.cachedUnit = "";
            root.updatedAt = 0;
            root.ensureFresh(true);
        }
        function onEnabledChanged() {
            if (root.enabled)
                root.ensureFresh(false);
            else
                root.loading = false;
        }
    }

    function ensureFresh(force: bool): void {
        if (!root.enabled)
            return;
        if (root.geocoding)
            return;
        if (!root.hasLocation) {
            const city = String(Config.dashboard.weather.city || "").trim();
            if (city.length > 0)
                root.requestGeocode(city);
            return;
        }
        const maxAge = Math.max(1, Config.dashboard.weather.refreshMin || 30) * 60000;
        const stale = root.current === null || root.updatedAt <= 0
            || Date.now() - root.updatedAt > maxAge
            || root.cachedUnit !== root.unit;
        if (force || stale)
            root.fetchForecast();
    }

    function onCoordsChanged(): void {
        const lat = root.latValue;
        const lon = root.lonValue;
        if (lat === root.lastSeenLat && lon === root.lastSeenLon)
            return;
        root.lastSeenLat = lat;
        root.lastSeenLon = lon;
        if (root.suppressCoordFetch)
            return;
        const city = String(Config.dashboard.weather.city || "").trim();
        if (!root.hasLocation && city.length === 0) {
            root.current = null;
            root.daily = [];
            root.updatedAt = 0;
            root.placeName = "";
            root.error = "";
            root.cachedUnit = "";
            return;
        }
        root.updatedAt = 0;
        root.placeName = "";
        root.ensureFresh(true);
    }

    function requestGeocode(city: string): void {
        const name = String(city || "").trim();
        root.pendingCity = name;
        if (name.length === 0) {
            geocodeDebounce.stop();
            return;
        }
        if (root.geocoding) {
            root.geocodeSeq++;
            root.geocoding = false;
            if (root.geocodeXhr) {
                try {
                    root.geocodeXhr.abort();
                } catch (error) {
                    // ignore abort errors
                }
            }
        }
        geocodeDebounce.restart();
    }

    function runGeocode(): void {
        const name = root.pendingCity;
        if (!name || root.geocoding)
            return;
        root.geocoding = true;
        const seq = ++root.geocodeSeq;
        const xhr = new XMLHttpRequest();
        root.geocodeXhr = xhr;
        let finished = false;

        function done(ok: bool): void {
            if (finished)
                return;
            finished = true;
            root.geocoding = false;
            if (seq !== root.geocodeSeq)
                return;
            if (ok && xhr.status === 200) {
                try {
                    const parsed = JSON.parse(xhr.responseText);
                    const results = parsed && parsed.results ? parsed.results : [];
                    if (results.length === 0) {
                        root.error = "City not found";
                    } else {
                        const hit = results[0];
                        const lat = Number(hit.latitude);
                        const lon = Number(hit.longitude);
                        root.lastSeenLat = lat;
                        root.lastSeenLon = lon;
                        root.suppressCoordFetch = true;
                        root.placeName = hit.name + (hit.country ? ", " + hit.country : "");
                        Config.dashboard.weather.lat = lat;
                        Config.dashboard.weather.lon = lon;
                        root.suppressCoordFetch = false;
                        root.updatedAt = 0;
                        root.error = "";
                        root.ensureFresh(true);
                    }
                } catch (error) {
                    root.error = "Location lookup failed";
                }
            } else {
                root.error = "Location lookup failed";
            }
            if (root.pendingCity.length > 0 && root.pendingCity !== name)
                geocodeDebounce.restart();
        }

        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4)
                done(xhr.status === 200);
        };
        xhr.onerror = function() { done(false); };
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?name="
            + encodeURIComponent(name) + "&count=1&language=en&format=json");
        xhr.send();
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
        let url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat
            + "&longitude=" + lon
            + "&current=temperature_2m,apparent_temperature,weather_code,relative_humidity_2m,wind_speed_10m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset"
            + "&timezone=auto&forecast_days=7";
        if (root.unit === "imperial")
            url += "&temperature_unit=fahrenheit&wind_speed_unit=mph";
        const xhr = new XMLHttpRequest();
        let finished = false;

        function done(ok: bool): void {
            if (finished)
                return;
            finished = true;
            root.fetching = false;
            root.loading = false;
            if (ok && xhr.status === 200) {
                try {
                    root.applyForecast(JSON.parse(xhr.responseText));
                    root.updatedAt = Date.now();
                    root.cachedUnit = root.unit;
                    root.error = "";
                    root.saveCache();
                } catch (error) {
                    root.error = "Bad weather response";
                }
            } else {
                root.error = root.current
                    ? "Offline — showing cached forecast"
                    : "Weather unavailable offline";
            }
            if (root.fetchQueued) {
                root.fetchQueued = false;
                root.fetchForecast();
            }
        }

        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4)
                done(xhr.status === 200);
        };
        xhr.onerror = function() { done(false); };
        xhr.open("GET", url);
        xhr.send();
    }

    function applyForecast(data): void {
        const parsed = Codes.buildForecast(data);
        root.current = parsed.current;
        root.daily = parsed.daily;
    }

    function loadCache(): void {
        let raw = "";
        try {
            raw = String(cacheFile.text() || "");
        } catch (error) {
            return;
        }
        if (raw.length === 0)
            return;
        try {
            const data = JSON.parse(raw);
            // Schema 2 adds humidity/wind/sunrise/sunset and a 7-day forecast;
            // ignore older caches so the next open fetches the new fields.
            if (data && data.schema === 2 && data.current && Array.isArray(data.daily)) {
                root.current = data.current;
                root.daily = data.daily;
                root.updatedAt = Number(data.updatedAt) || 0;
                root.placeName = data.placeName || "";
                root.cachedUnit = data.unit || "";
            }
        } catch (error) {
            // ignore corrupt cache
        }
    }

    function saveCache(): void {
        const payload = {
            schema: 2,
            placeName: root.placeName,
            unit: root.unit,
            updatedAt: root.updatedAt,
            current: root.current,
            daily: root.daily
        };
        cacheFile.setText(JSON.stringify(payload));
    }

    Timer {
        id: geocodeDebounce
        interval: 600
        repeat: false
        onTriggered: root.runGeocode()
    }

    Timer {
        interval: Math.max(1, Config.dashboard.weather.refreshMin || 30) * 60000
        repeat: true
        running: root.enabled && root.hasLocation
        onTriggered: root.ensureFresh(false)
    }

    Process {
        id: mkdirProc
        command: ["mkdir", "-p", root.stateDir]
    }

    FileView {
        id: cacheFile
        path: root.cachePath
        blockLoading: true
        printErrors: false
    }
}
