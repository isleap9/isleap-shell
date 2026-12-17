pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "LrcParser.js" as Lrc

// Synced lyrics from LRCLIB (https://lrclib.net, no API key) for the active
// MPRIS player. Requests are only made while the Media tab is active and are
// cached per track for the session. Falls back from /api/get to /api/search
// when the exact duration/album does not match.
Singleton {
    id: root

    property bool active: false
    property string trackId: ""
    property string attemptedId: ""
    property bool loading: false
    property string error: ""
    property bool instrumental: false
    property bool synced: false
    property var lines: []
    property string plainText: ""
    property var cache: ({})

    property int requestSeq: 0
    property var xhrRef: null

    readonly property bool hasLyrics: root.lines.length > 0 || root.plainText.length > 0
    readonly property int activeIndex: {
        if (!root.synced || root.lines.length === 0)
            return -1;
        const pos = Number(Player.position) || 0;
        let lo = 0;
        let hi = root.lines.length - 1;
        let answer = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (root.lines[mid].time <= pos + 0.15) {
                answer = mid;
                lo = mid + 1;
            } else {
                hi = mid - 1;
            }
        }
        return answer;
    }

    function currentTrackId(): string {
        if (!Player.available)
            return "";
        return [Player.title, Player.artist, Player.album, Math.round(Player.length || 0)].join("|");
    }

    function resetFields(): void {
        root.loading = false;
        root.error = "";
        root.instrumental = false;
        root.synced = false;
        root.lines = [];
        root.plainText = "";
    }

    function applyEntry(entry): void {
        root.lines = entry.lines || [];
        root.synced = !!entry.synced;
        root.plainText = entry.plainText || "";
        root.instrumental = !!entry.instrumental;
        root.error = entry.error || "";
        root.loading = false;
    }

    function ensure(): void {
        const id = root.currentTrackId();
        if (id !== root.trackId) {
            root.trackId = id;
            root.requestSeq++;
            root.xhrRef = null;
            root.resetFields();
            if (id.length === 0)
                return;
            const cached = root.cache[id];
            if (cached) {
                root.attemptedId = id;
                root.applyEntry(cached);
                return;
            }
        }
        if (root.active && root.trackId.length > 0 && root.trackId !== root.attemptedId && !root.cache[root.trackId])
            root.fetch(root.trackId);
    }

    function store(id: string, entry): void {
        const next = {};
        for (const key in root.cache)
            next[key] = root.cache[key];
        next[id] = entry;
        root.cache = next;
    }

    function entryFromPayload(data): var {
        if (!data)
            return null;
        if (data.instrumental)
            return { instrumental: true, lines: [], synced: false, plainText: "", error: "" };
        const syncedRaw = data.syncedLyrics || "";
        if (syncedRaw.length > 0) {
            const lines = Lrc.parse(syncedRaw);
            if (lines.length > 0)
                return { instrumental: false, lines: lines, synced: true, plainText: "", error: "" };
        }
        const plain = data.plainLyrics || "";
        if (plain.length > 0)
            return { instrumental: false, lines: [], synced: false, plainText: plain, error: "" };
        return null;
    }

    function fetch(id: string): void {
        const artist = Player.artist || "";
        const title = Player.title || "";
        const album = Player.album || "";
        const duration = Math.round(Player.length || 0);
        if (title.length === 0)
            return;

        const seq = ++root.requestSeq;
        root.attemptedId = id;
        root.loading = true;
        root.error = "";

        let url = "https://lrclib.net/api/get?artist_name=" + encodeURIComponent(artist)
            + "&track_name=" + encodeURIComponent(title)
            + "&album_name=" + encodeURIComponent(album);
        // LRCLIB rejects durations above one hour (e.g. long YouTube videos);
        // omit it there and let the search fallback match by title/artist.
        if (duration > 0 && duration <= 3600)
            url += "&duration=" + duration;

        function finish(entry): void {
            if (seq !== root.requestSeq || id !== root.trackId)
                return;
            const finalEntry = entry || { instrumental: false, lines: [], synced: false, plainText: "", error: "No lyrics found" };
            root.store(id, finalEntry);
            root.applyEntry(finalEntry);
        }

        function fallbackSearch(): void {
            const searchUrl = "https://lrclib.net/api/search?track_name=" + encodeURIComponent(title)
                + "&artist_name=" + encodeURIComponent(artist);
            const searchXhr = new XMLHttpRequest();
            root.xhrRef = searchXhr;
            let done = false;
            function completeSearch(): void {
                if (done)
                    return;
                done = true;
                if (seq !== root.requestSeq || id !== root.trackId)
                    return;
                if (searchXhr.status !== 200) {
                    finish(searchXhr.status === 0
                        ? { instrumental: false, lines: [], synced: false, plainText: "", error: "Lyrics unavailable offline" }
                        : null);
                    return;
                }
                try {
                    const results = JSON.parse(searchXhr.responseText);
                    if (!Array.isArray(results) || results.length === 0) {
                        finish(null);
                        return;
                    }
                    let best = null;
                    let bestScore = -1;
                    for (const item of results) {
                        const candidate = root.entryFromPayload(item);
                        if (!candidate)
                            continue;
                        let score = candidate.synced ? 10 : 1;
                        if (duration > 0 && isFinite(Number(item.duration)))
                            score -= Math.min(5, Math.abs(Number(item.duration) - duration) / 5);
                        if (score > bestScore) {
                            bestScore = score;
                            best = candidate;
                        }
                    }
                    finish(best);
                } catch (error) {
                    finish(null);
                }
            }
            searchXhr.onreadystatechange = function() {
                if (searchXhr.readyState === 4)
                    completeSearch();
            };
            searchXhr.onerror = function() { completeSearch(); };
            searchXhr.open("GET", searchUrl);
            searchXhr.send();
        }

        const xhr = new XMLHttpRequest();
        root.xhrRef = xhr;
        let finished = false;
        function completeGet(): void {
            if (finished)
                return;
            finished = true;
            if (seq !== root.requestSeq || id !== root.trackId)
                return;
            if (xhr.status === 200) {
                try {
                    finish(root.entryFromPayload(JSON.parse(xhr.responseText)));
                } catch (error) {
                    finish(null);
                }
            } else if (xhr.status === 404 || xhr.status === 400) {
                fallbackSearch();
            } else if (xhr.status === 0) {
                finish({ instrumental: false, lines: [], synced: false, plainText: "", error: "Lyrics unavailable offline" });
            } else {
                fallbackSearch();
            }
        }
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4)
                completeGet();
        };
        xhr.onerror = function() { completeGet(); };
        xhr.open("GET", url);
        xhr.send();
    }

    onActiveChanged: {
        if (root.active)
            root.ensure();
    }

    Component.onCompleted: root.ensure()

    // MPRIS updates title/artist/album/length one at a time; wait for the
    // burst to settle before requesting lyrics for the new track.
    Timer {
        id: syncDebounce
        interval: 250
        repeat: false
        onTriggered: root.ensure()
    }

    Connections {
        target: Player

        function onTitleChanged() { syncDebounce.restart(); }
        function onArtistChanged() { syncDebounce.restart(); }
        function onAlbumChanged() { syncDebounce.restart(); }
        function onLengthChanged() { syncDebounce.restart(); }
        function onAvailableChanged() { syncDebounce.restart(); }
    }
}
