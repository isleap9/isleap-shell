.pragma library
.import "NeteaseLyrics.js" as Netease

// XHR helpers for the online lyrics backends (LRCLIB and NetEase).

function getJson(url, callback) {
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
        callback({ status: xhr.status, ok: xhr.status === 200, data: data });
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

function hasLrclibLyrics(payload) {
    return !!payload && (payload.instrumental || (payload.syncedLyrics || "").length > 0 || (payload.plainLyrics || "").length > 0);
}

function requestLrclib(artist, title, album, duration, callback) {
    let url = "https://lrclib.net/api/get?artist_name=" + encodeURIComponent(artist)
        + "&track_name=" + encodeURIComponent(title)
        + "&album_name=" + encodeURIComponent(album);
    if (duration > 0 && duration <= 3600)
        url += "&duration=" + duration;

    function searchFallback() {
        const searchUrl = "https://lrclib.net/api/search?track_name=" + encodeURIComponent(title)
            + "&artist_name=" + encodeURIComponent(artist);
        getJson(searchUrl, result => {
            if (!result.ok) {
                callback({ status: result.status === 0 ? "offline" : "none" });
                return;
            }
            const results = Array.isArray(result.data) ? result.data : [];
            let best = null;
            let bestScore = -1;
            for (const item of results) {
                if (!hasLrclibLyrics(item))
                    continue;
                let score = (item.syncedLyrics || "").length > 0 ? 10 : 1;
                if (duration > 0 && isFinite(Number(item.duration)))
                    score -= Math.min(5, Math.abs(Number(item.duration) - duration) / 5);
                if (score > bestScore) {
                    bestScore = score;
                    best = item;
                }
            }
            callback(best ? { status: "ok", payload: best } : { status: "none" });
        });
    }

    getJson(url, result => {
        if (result.ok && hasLrclibLyrics(result.data))
            callback({ status: "ok", payload: result.data });
        else if (result.ok)
            searchFallback();
        else if (result.status === 404 || result.status === 400)
            searchFallback();
        else if (result.status === 0)
            callback({ status: "offline" });
        else
            searchFallback();
    });
}

function requestNeteaseSearch(title, artist, callback) {
    const url = "https://music.163.com/api/search/get/web?csrf_token=&s="
        + encodeURIComponent((title + " " + artist).trim()) + "&type=1&offset=0&total=true&limit=5";
    getJson(url, result => {
        if (result.status !== 200 || !result.data) {
            callback({ status: result.status === 0 ? "offline" : "none", songs: [] });
            return;
        }
        const songs = Netease.parseSearch(result.data);
        callback({ status: songs.length > 0 ? "ok" : "none", songs: songs });
    });
}

function requestNeteaseLyric(id, callback) {
    const url = "https://music.163.com/api/song/lyric?id=" + encodeURIComponent(id) + "&lv=-1&tv=-1";
    getJson(url, result => {
        if (result.status !== 200 || !result.data) {
            callback({ status: result.status === 0 ? "offline" : "none", lrc: "", instrumental: false });
            return;
        }
        const parsed = Netease.parseLyric(result.data);
        callback({ status: "ok", lrc: parsed.lrc, instrumental: parsed.instrumental });
    });
}
