.pragma library

// XHR helpers for the Open-Meteo forecast/geocoding APIs and ip-api IP
// geolocation. Callbacks receive plain result objects.

function request(url, callback) {
    const xhr = new XMLHttpRequest();
    let finished = false;
    function done() {
        if (finished)
            return;
        finished = true;
        let data = null;
        try {
            data = JSON.parse(xhr.responseText || "");
        } catch (error) {
            data = null;
        }
        callback({
            status: xhr.status,
            ok: xhr.status === 200,
            data: data,
            remaining: xhr.getResponseHeader("x-rl"),
            ttl: xhr.getResponseHeader("x-ttl")
        });
    }
    xhr.onreadystatechange = function() {
        if (xhr.readyState === 4)
            done();
    };
    xhr.onerror = function() { done(); };
    xhr.open("GET", url);
    xhr.send();
    return xhr;
}

function requestGeocode(city, callback) {
    return request("https://geocoding-api.open-meteo.com/v1/search?name=" + encodeURIComponent(city)
        + "&count=1&language=en&format=json", result => {
        if (!result.ok || !result.data || !result.data.results || result.data.results.length === 0) {
            callback(null);
            return;
        }
        const hit = result.data.results[0];
        const lat = Number(hit.latitude);
        const lon = Number(hit.longitude);
        if (!isFinite(lat) || !isFinite(lon)) {
            callback(null);
            return;
        }
        callback({ lat: lat, lon: lon, name: hit.name || city, country: hit.country || "" });
    });
}

function requestIpLocation(callback) {
    return request("http://ip-api.com/json?fields=status,message,city,lat,lon", result => {
        const remaining = result.remaining;
        const ttl = Number(result.ttl);
        const limited = result.status === 429 || (remaining !== null && remaining !== undefined && Number(remaining) === 0);
        if (limited) {
            callback({ rateLimited: true, ttl: isFinite(ttl) && ttl > 0 ? ttl : 60 });
            return;
        }
        if (!result.ok || !result.data || result.data.status !== "success") {
            callback(null);
            return;
        }
        const lat = Number(result.data.lat);
        const lon = Number(result.data.lon);
        if (!isFinite(lat) || !isFinite(lon)) {
            callback(null);
            return;
        }
        callback({ rateLimited: false, lat: lat, lon: lon, city: String(result.data.city || "") });
    });
}
