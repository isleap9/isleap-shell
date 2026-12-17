pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "LrcParser.js" as Lrc
import "LyricsFiles.js" as Files
import "NeteaseLyrics.js" as Netease

// Synced lyrics for the active MPRIS player. Backends: local .lrc files
// (Config.paths.lyricsDir), LRCLIB and NetEase, chained according to
// Config.services.lyricsBackend. Requests are only made while the Media tab
// is active and are cached per track for the session.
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
    property string backend: ""
    property int offset: 0
    property var candidates: []

    property int requestSeq: 0
    property var xhrRef: null

    property var _backendQueue: []
    property int _backendIndex: 0
    property bool _sawOffline: false
    property int _listSeq: 0
    property string _localListText: ""
    property int _localSeq: 0
    property string _lyricsDir: ""
    property var _neteaseList: []
    property int _neteaseIndex: 0

    readonly property bool hasLyrics: root.lines.length > 0 || root.plainText.length > 0
    readonly property int activeIndex: {
        if (!root.synced || root.lines.length === 0)
            return -1;
        const pos = Number(Player.position) || 0;
        const limit = pos + 0.15 + root.offset / 1000;
        let lo = 0;
        let hi = root.lines.length - 1;
        let answer = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (root.lines[mid].time <= limit) {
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
        root.backend = "";
        root.candidates = [];
        root._backendQueue = [];
        root._backendIndex = 0;
        root._sawOffline = false;
        root._listSeq = 0;
        root._localSeq = 0;
        root._neteaseList = [];
        root._neteaseIndex = 0;
    }

    function entry(backend: string, fields): var {
        const base = { backend: backend, instrumental: false, lines: [], synced: false, plainText: "", error: "" };
        return Object.assign(base, fields || {});
    }

    function addCandidate(candidate): void {
        const exists = root.candidates.some(item => item.backend === candidate.backend && item.id === candidate.id);
        if (!exists)
            root.candidates = [...root.candidates, candidate];
    }

    function applyEntry(entry): void {
        root.lines = entry.lines || [];
        root.synced = !!entry.synced;
        root.plainText = entry.plainText || "";
        root.instrumental = !!entry.instrumental;
        root.error = entry.error || "";
        root.backend = entry.backend || "";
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
            return root.entry("lrclib", { instrumental: true });
        const syncedRaw = data.syncedLyrics || "";
        if (syncedRaw.length > 0) {
            const parsed = Lrc.parse(syncedRaw);
            if (parsed.length > 0)
                return root.entry("lrclib", { lines: parsed, synced: true });
        }
        const plain = data.plainLyrics || "";
        if (plain.length > 0)
            return root.entry("lrclib", { plainText: plain });
        return null;
    }

    function lyricsDir(): string {
        let dir = String(Config.paths.lyricsDir || "").trim();
        if (dir.startsWith("~/"))
            dir = Quickshell.env("HOME") + dir.slice(1);
        return dir;
    }

    function fetch(id: string): void {
        const title = Player.title || "";
        if (title.length === 0)
            return;
        const seq = ++root.requestSeq;
        root.attemptedId = id;
        root.loading = true;
        root.error = "";
        root._backendQueue = Files.backendOrder(Config.services.lyricsBackend);
        root._backendIndex = 0;
        root._sawOffline = false;
        root.tryNextBackend(seq);
    }

    function tryNextBackend(seq: int): void {
        if (seq !== root.requestSeq)
            return;
        if (root._backendIndex >= root._backendQueue.length) {
            const finalEntry = root.entry("", {
                error: root._sawOffline ? "Lyrics unavailable offline" : "No lyrics found"
            });
            root.store(root.trackId, finalEntry);
            root.applyEntry(finalEntry);
            return;
        }
        const backend = root._backendQueue[root._backendIndex++];
        if (backend === "local")
            root.tryLocal(seq);
        else if (backend === "lrclib")
            root.tryLrclib(seq);
        else if (backend === "netease")
            root.tryNetease(seq);
        else
            root.tryNextBackend(seq);
    }

    function finishBackend(seq: int, ok: bool, entry): void {
        if (seq !== root.requestSeq || root.trackId !== root.attemptedId)
            return;
        if (ok && entry) {
            root.store(root.trackId, entry);
            root.applyEntry(entry);
            return;
        }
        root.tryNextBackend(seq);
    }

    // ── Local .lrc backend ───────────────────────────────────────────────
    function tryLocal(seq: int): void {
        const dir = root.lyricsDir();
        if (dir.length === 0) {
            root.tryNextBackend(seq);
            return;
        }
        root._lyricsDir = dir;
        root._listSeq = seq;
        root._localListText = "";
        localListProc.command = ["find", dir, "-maxdepth", "1", "-type", "f", "-iname", "*.lrc", "-printf", "%f\\n"];
        localListProc.running = true;
    }

    function handleLocalList(exitCode: int): void {
        const seq = root._listSeq;
        root._listSeq = 0;
        if (seq !== root.requestSeq)
            return;
        if (exitCode !== 0) {
            root.tryNextBackend(seq);
            return;
        }
        const files = String(root._localListText || "").split(/\r?\n/).filter(line => line.trim().length > 0);
        const match = Files.findLocalFile(files, Player.artist || "", Player.title || "");
        if (match.length === 0) {
            root.tryNextBackend(seq);
            return;
        }
        root.addCandidate({
            backend: "local",
            id: match,
            title: Player.title || "",
            artist: Player.artist || "",
            album: Player.album || "",
            duration: Math.round(Player.length || 0)
        });
        root.loadLocalFile(seq, match);
    }

    function loadLocalFile(seq: int, filename: string): void {
        const dir = root.lyricsDir();
        root._localSeq = seq;
        localFileView.path = dir + "/" + filename;
        localFileView.reload();
    }

    function handleLocalLoaded(): void {
        if (root._localSeq === 0)
            return;
        const seq = root._localSeq;
        root._localSeq = 0;
        if (seq !== root.requestSeq)
            return;
        let raw = "";
        try {
            raw = String(localFileView.text() || "");
        } catch (error) {
            raw = "";
        }
        const parsed = Lrc.parse(raw);
        if (parsed.length > 0)
            root.finishBackend(seq, true, root.entry("local", { lines: parsed, synced: true }));
        else if (raw.trim().length > 0)
            root.finishBackend(seq, true, root.entry("local", { plainText: raw.trim() }));
        else
            root.finishBackend(seq, false, null);
    }

    function handleLocalFailed(): void {
        if (root._localSeq === 0)
            return;
        const seq = root._localSeq;
        root._localSeq = 0;
        root.finishBackend(seq, false, null);
    }

    // ── LRCLIB backend ───────────────────────────────────────────────────
    function tryLrclib(seq: int): void {
        const artist = Player.artist || "";
        const title = Player.title || "";
        const album = Player.album || "";
        const duration = Math.round(Player.length || 0);
        if (title.length === 0) {
            root.tryNextBackend(seq);
            return;
        }
        let url = "https://lrclib.net/api/get?artist_name=" + encodeURIComponent(artist)
            + "&track_name=" + encodeURIComponent(title)
            + "&album_name=" + encodeURIComponent(album);
        if (duration > 0 && duration <= 3600)
            url += "&duration=" + duration;

        function valid(entry): bool {
            return !!entry && (entry.lines.length > 0 || entry.plainText.length > 0 || entry.instrumental);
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
                if (seq !== root.requestSeq)
                    return;
                if (searchXhr.status !== 200) {
                    if (searchXhr.status === 0)
                        root._sawOffline = true;
                    root.finishBackend(seq, false, null);
                    return;
                }
                try {
                    const results = JSON.parse(searchXhr.responseText);
                    if (!Array.isArray(results) || results.length === 0) {
                        root.finishBackend(seq, false, null);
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
                    if (valid(best)) {
                        root.addCandidate({ backend: "lrclib", id: root.trackId, title: title, artist: artist, album: album, duration: duration });
                        root.finishBackend(seq, true, best);
                    } else {
                        root.finishBackend(seq, false, null);
                    }
                } catch (error) {
                    root.finishBackend(seq, false, null);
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
            if (seq !== root.requestSeq)
                return;
            if (xhr.status === 200) {
                try {
                    const parsed = root.entryFromPayload(JSON.parse(xhr.responseText));
                    if (valid(parsed)) {
                        root.addCandidate({ backend: "lrclib", id: root.trackId, title: title, artist: artist, album: album, duration: duration });
                        root.finishBackend(seq, true, parsed);
                    } else {
                        fallbackSearch();
                    }
                } catch (error) {
                    fallbackSearch();
                }
            } else if (xhr.status === 404 || xhr.status === 400) {
                fallbackSearch();
            } else if (xhr.status === 0) {
                root._sawOffline = true;
                root.finishBackend(seq, false, null);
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

    // ── NetEase backend ──────────────────────────────────────────────────
    function tryNetease(seq: int): void {
        const title = Player.title || "";
        const artist = Player.artist || "";
        if (title.length === 0) {
            root.tryNextBackend(seq);
            return;
        }
        const searchUrl = "https://music.163.com/api/search/get/web?csrf_token=&s="
            + encodeURIComponent((title + " " + artist).trim()) + "&type=1&offset=0&total=true&limit=5";
        const xhr = new XMLHttpRequest();
        root.xhrRef = xhr;
        let finished = false;
        function complete(): void {
            if (finished)
                return;
            finished = true;
            if (seq !== root.requestSeq)
                return;
            if (xhr.status !== 200) {
                if (xhr.status === 0)
                    root._sawOffline = true;
                root.tryNextBackend(seq);
                return;
            }
            let list = [];
            try {
                list = Netease.parseSearch(JSON.parse(xhr.responseText));
            } catch (error) {
                list = [];
            }
            if (list.length === 0) {
                root.tryNextBackend(seq);
                return;
            }
            const candidates = list.map(item => ({
                backend: "netease",
                id: item.id,
                title: item.title,
                artist: item.artist,
                album: item.album,
                duration: item.duration
            }));
            root._neteaseList = candidates;
            root._neteaseIndex = 0;
            for (const candidate of candidates)
                root.addCandidate(candidate);
            root.tryNeteaseCandidate(seq);
        }
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4)
                complete();
        };
        xhr.onerror = function() { complete(); };
        xhr.open("GET", searchUrl);
        xhr.send();
    }

    function tryNeteaseCandidate(seq: int): void {
        if (seq !== root.requestSeq)
            return;
        if (root._neteaseIndex >= root._neteaseList.length) {
            root.tryNextBackend(seq);
            return;
        }
        const candidate = root._neteaseList[root._neteaseIndex++];
        root.loadNeteaseLyric(seq, candidate.id);
    }

    function loadNeteaseLyric(seq: int, id: string): void {
        const xhr = new XMLHttpRequest();
        root.xhrRef = xhr;
        let finished = false;
        function complete(): void {
            if (finished)
                return;
            finished = true;
            if (seq !== root.requestSeq)
                return;
            if (xhr.status !== 200) {
                if (xhr.status === 0)
                    root._sawOffline = true;
                if (root._neteaseIndex < root._neteaseList.length)
                    root.tryNeteaseCandidate(seq);
                else
                    root.tryNextBackend(seq);
                return;
            }
            let parsed = { lrc: "", instrumental: false };
            try {
                parsed = Netease.parseLyric(JSON.parse(xhr.responseText));
            } catch (error) {
                parsed = { lrc: "", instrumental: false };
            }
            if (parsed.instrumental) {
                root.finishBackend(seq, true, root.entry("netease", { instrumental: true }));
                return;
            }
            const parsedLines = Lrc.parse(parsed.lrc || "");
            if (parsedLines.length > 0) {
                root.finishBackend(seq, true, root.entry("netease", { lines: parsedLines, synced: true }));
            } else if (String(parsed.lrc || "").trim().length > 0) {
                root.finishBackend(seq, true, root.entry("netease", { plainText: String(parsed.lrc).trim() }));
            } else if (root._neteaseIndex < root._neteaseList.length) {
                root.tryNeteaseCandidate(seq);
            } else {
                root.tryNextBackend(seq);
            }
        }
        xhr.onreadystatechange = function() {
            if (xhr.readyState === 4)
                complete();
        };
        xhr.onerror = function() { complete(); };
        xhr.open("GET", "https://music.163.com/api/song/lyric?id=" + encodeURIComponent(id) + "&lv=-1&tv=-1");
        xhr.send();
    }

    function selectCandidate(index: int): void {
        const candidate = root.candidates[index];
        if (!candidate || root.trackId.length === 0)
            return;
        const seq = ++root.requestSeq;
        root.attemptedId = root.trackId;
        root.loading = true;
        root.error = "";
        root.backend = "";
        root._sawOffline = false;
        root._backendQueue = [];
        root._backendIndex = 0;
        root._neteaseList = [];
        root._neteaseIndex = 0;
        if (candidate.backend === "local") {
            root.loadLocalFile(seq, candidate.id);
        } else if (candidate.backend === "netease") {
            root.loadNeteaseLyric(seq, candidate.id);
        } else if (candidate.backend === "lrclib") {
            root._backendQueue = ["lrclib"];
            root.tryLrclib(seq);
        }
    }

    onActiveChanged: {
        if (root.active)
            root.ensure();
    }

    Component.onCompleted: root.ensure()

    Process {
        id: localListProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: root._localListText = this.text
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => root.handleLocalList(exitCode)
    }

    FileView {
        id: localFileView
        path: ""
        blockLoading: true
        printErrors: false
        onLoaded: root.handleLocalLoaded()
        onLoadFailed: err => root.handleLocalFailed()
    }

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
