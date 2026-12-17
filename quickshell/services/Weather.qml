pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "WeatherCodes.js" as Codes
import "WeatherHelpers.js" as Helpers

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
        Config.services.weatherLocation,
        Config.dashboard.weather.city,
        Config.dashboard.weather.lat,
        Config.dashboard.weather.lon
    )

    property var overrideCoords: null
    property string overrideKey: ""
    property bool ipPending: false
    property double ipBlockedUntil: 0
    property var ipXhr: null
    property string lastLocationKey: ""
    property string lastUnit: ""
    property string lastConfigCity: ""

    readonly property var latValue: {
        const mode = root.locationMode;
        if (mode.kind === "coords")
            return mode.lat;
        if (root.overrideCoords && ((mode.kind === "city" && root.overrideKey === "city:" + mode.city) || (mode.kind === "ip" && root.overrideKey === "ip")))
            return root.overrideCoords.lat;
        return null;
    }

    readonly property var lonValue: {
        const mode = root.locationMode;
        if (mode.kind === "coords")
            return mode.lon;
        if (root.overrideCoords && ((mode.kind === "city" && root.overrideKey === "city:" + mode.city) || (mode.kind === "ip" && root.overrideKey === "ip")))
            return root.overrideCoords.lon;
        return null;
    }

    readonly property bool hasLocation: root.latValue !== null && root.lonValue !== null
    readonly property string cityLabel: root.placeName.length > 0
        ? root.placeName
        : (root.locationMode.kind === "city" ? root.locationMode.city : (Config.dashboard.weather.city || "Weather"))

    property bool dashboardActive: false
    property bool loading: false
    property string error: ""
    property double updatedAt: 0
    property string cachedUnit: ""
    property string placeName: ""
    property var current: null
    property var daily: []
    property var hourlyForecast: []

    property bool geocoding: false
    property string pendingCity: ""
    property int geocodeSeq: 0
    property var geocodeXhr: null

    property bool fetching: false
    property bool fetchQueued: false
    property bool suppressCoordFetch: false

    onDashboardActiveChanged: {
        if (root.dashboardActive)
            root.ensureFresh(false);
    }

    function locationKey(): string {
        const mode = root.locationMode;
        if (mode.kind === "coords")
            return "coords:" + mode.lat + "," + mode.lon;
        if (mode.kind === "city")
            return "city:" + mode.city;
        return "ip";
    }

    function cancelGeocode(): void {
        geocodeDebounce.stop();
        root.geocodeSeq++;
        root.geocoding = false;
        root.pendingCity = "";
        if (root.geocodeXhr) {
            try {
                root.geocodeXhr.abort();
            } catch (error) {
                // ignore abort errors
            }
            root.geocodeXhr = null;
        }
    }

    function cancelIpLookup(): void {
        if (root.ipXhr) {
            try {
                root.ipXhr.abort();
            } catch (error) {
                // ignore abort errors
            }
            root.ipXhr = null;
        }
        root.ipPending = false;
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
        root.overrideCoords = null;
        root.overrideKey = "";
        root.placeName = "";
        root.updatedAt = 0;
        root.error = "";
        if (mode.kind === "city") {
            root.requestGeocode(mode.city);
            return;
        }
        if (mode.kind === "ip") {
            root.requestIpLocation();
            return;
        }
        root.ensureFresh(true);
    }

    function handleUnitChanged(): void {
        if (root.unit === root.lastUnit)
            return;
        root.lastUnit = root.unit;
        root.cachedUnit = "";
        root.updatedAt = 0;
        root.ensureFresh(true);
    }

    function handleConfigCityChanged(): void {
        const city = String(Config.dashboard.weather.city || "").trim();
        if (city === root.lastConfigCity)
            return;
        root.lastConfigCity = city;
        if (Config.services.weatherLocation.trim().length > 0)
            return;
        root.cancelGeocode();
        root.overrideCoords = null;
        root.overrideKey = "";
        root.placeName = "";
        root.updatedAt = 0;
        root.error = "";
        if (city.length > 0) {
            root.requestGeocode(city);
        } else {
            root.handleLocationChanged(true);
        }
    }

    function ensureFresh(force: bool): void {
        if (!root.enabled)
            return;
        if (root.geocoding)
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
            || Date.now() - root.updatedAt > maxAge
            || root.cachedUnit !== root.unit;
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
            if (root.geocodeXhr === xhr)
                root.geocodeXhr = null;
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
                        const cityMode = root.locationMode.kind === "city";
                        if (cityMode && root.locationMode.city === name) {
                            root.overrideCoords = { lat: lat, lon: lon };
                            root.overrideKey = "city:" + name;
                            root.lastLocationKey = root.locationKey();
                        } else {
                            root.suppressCoordFetch = true;
                            Config.dashboard.weather.lat = lat;
                            Config.dashboard.weather.lon = lon;
                            root.suppressCoordFetch = false;
                            root.lastLocationKey = "coords:" + lat + "," + lon;
                        }
                        root.placeName = hit.name + (hit.country ? ", " + hit.country : "");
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

    function requestIpLocation(): void {
        if (root.ipPending || Date.now() < root.ipBlockedUntil)
            return;
        if (root.current !== null)
            return;
        root.ipPending = true;
        const xhr = new XMLHttpRequest();
        root.ipXhr = xhr;
        let finished = false;

        function done(): void {
            if (finished)
                return;
            finished = true;
            root.ipPending = false;
            if (root.ipXhr === xhr)
                root.ipXhr = null;
            const remaining = xhr.getResponseHeader("x-rl");
            const ttl = Number(xhr.getResponseHeader("x-ttl"));
            if (xhr.status === 429 || (remaining !== null && Number(remaining) === 0)) {
                const delay = isFinite(ttl) && ttl > 0 ? (ttl + 1) * 1000 : 61000;
                root.ipBlockedUntil = Date.now() + delay;
            }
            if (xhr.status !== 200)
                return;
            try {
                const data = JSON.parse(xhr.responseText);
                const lat = Number(data.lat);
                const lon = Number(data.lon);
                if (data.status !== "success" || !isFinite(lat) || !isFinite(lon))
                    return;
                root.overrideCoords = { lat: lat, lon: lon };
                root.overrideKey = "ip";
                root.placeName = String(data.city || "");
                root.updatedAt = 0;
                root.error = "";
                root.ensureFresh(true);
            } catch (error) {
                // ignore malformed ip-api responses
            }
        }

        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4)
                done();
        };
        xhr.onerror = function() { done(); };
        xhr.open("GET", "http://ip-api.com/json?fields=status,message,city,lat,lon");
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
            + "&hourly=temperature_2m,weather_code"
            + "&timezone=auto&forecast_days=7";
        if (root.unit === "fahrenheit")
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
        const adjusted = Helpers.applyUnit(parsed, root.unit);
        root.current = adjusted.current;
        root.daily = adjusted.daily;
        root.hourlyForecast = Helpers.parseHourly(data, root.unit === "kelvin" ? 273.15 : 0);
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
            // Schema 3 adds the hourly forecast; older caches are ignored.
            if (data && data.schema === 3 && data.current && Array.isArray(data.daily)) {
                root.current = data.current;
                root.daily = data.daily;
                root.hourlyForecast = Array.isArray(data.hourly) ? data.hourly : [];
                root.updatedAt = Number(data.updatedAt) || 0;
                root.placeName = data.placeName || "";
                root.cachedUnit = data.unit || "";
                if (root.locationMode.kind === "ip" && data.coords
                    && isFinite(Number(data.coords.lat)) && isFinite(Number(data.coords.lon))) {
                    root.overrideCoords = { lat: Number(data.coords.lat), lon: Number(data.coords.lon) };
                    root.overrideKey = "ip";
                }
            }
        } catch (error) {
            // ignore corrupt cache
        }
    }

    function saveCache(): void {
        const payload = {
            schema: 3,
            placeName: root.placeName,
            unit: root.unit,
            updatedAt: root.updatedAt,
            current: root.current,
            daily: root.daily,
            hourly: root.hourlyForecast,
            coords: (root.latValue !== null && root.lonValue !== null)
                ? { lat: root.latValue, lon: root.lonValue }
                : null
        };
        cacheFile.setText(JSON.stringify(payload));
    }

    Component.onCompleted: {
        mkdirProc.running = true;
        root.lastUnit = root.unit;
        root.lastLocationKey = root.locationKey();
        root.lastConfigCity = String(Config.dashboard.weather.city || "").trim();
        root.loadCache();
        if (root.locationMode.kind === "ip") {
            if (root.hasLocation)
                root.ensureFresh(false);
            else
                root.requestIpLocation();
        } else if (root.hasLocation) {
            root.ensureFresh(false);
        } else if (root.locationMode.kind === "city") {
            root.requestGeocode(root.locationMode.city);
        }
    }

    Connections {
        target: Config.services
        function onWeatherLocationChanged(): void { root.handleLocationChanged(false); }
        function onWeatherUnitsChanged(): void { root.handleUnitChanged(); }
    }

    Connections {
        target: Config.dashboard.weather
        function onCityChanged(): void { root.handleConfigCityChanged(); }
        function onLatChanged(): void {
            if (!root.suppressCoordFetch)
                root.handleLocationChanged(false);
        }
        function onLonChanged(): void {
            if (!root.suppressCoordFetch)
                root.handleLocationChanged(false);
        }
        function onUnitChanged(): void { root.handleUnitChanged(); }
        function onEnabledChanged(): void {
            if (root.enabled)
                root.ensureFresh(false);
            else
                root.loading = false;
        }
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
