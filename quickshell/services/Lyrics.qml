pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "LyricsFiles.js" as Files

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
    property var _backendQueue: []
    property int _backendIndex: 0
    property bool _sawOffline: false

    readonly property bool hasLyrics: root.lines.length > 0 || root.plainText.length > 0
    readonly property int activeIndex: {
        if (!root.synced || root.lines.length === 0)
            return -1;
        const limit = (Number(Player.position) || 0) + 0.15 + root.offset / 1000;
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
        root.loading = false; root.error = ""; root.instrumental = false; root.synced = false;
        root.lines = []; root.plainText = ""; root.backend = ""; root.candidates = [];
        root._backendQueue = []; root._backendIndex = 0; root._sawOffline = false;
    }

    function addCandidate(candidate): void {
        if (!root.candidates.some(item => item.backend === candidate.backend && item.id === candidate.id))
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

    function lyricsDir(): string {
        let dir = String(Config.paths.lyricsDir || "").trim();
        if (dir.startsWith("~/"))
            dir = Quickshell.env("HOME") + dir.slice(1);
        return dir;
    }

    function fetch(id: string): void {
        if ((Player.title || "").length === 0)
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
            const finalEntry = { backend: "", instrumental: false, lines: [], synced: false, plainText: "",
                error: root._sawOffline ? "Lyrics unavailable offline" : "No lyrics found" };
            root.store(root.trackId, finalEntry);
            root.applyEntry(finalEntry);
            return;
        }
        const backend = root._backendQueue[root._backendIndex++];
        const artist = Player.artist || "";
        const title = Player.title || "";
        const album = Player.album || "";
        const duration = Math.round(Player.length || 0);
        if (backend === "local")
            fetcher.fetchLocal(seq, root.lyricsDir(), artist, title, album, duration);
        else if (backend === "lrclib")
            fetcher.fetchLrclib(seq, root.trackId, artist, title, album, duration);
        else if (backend === "netease")
            fetcher.fetchNetease(seq, title, artist);
        else
            root.tryNextBackend(seq);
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
        if (candidate.backend === "local") {
            fetcher.selectLocal(seq, root.lyricsDir(), candidate.id);
        } else if (candidate.backend === "netease") {
            fetcher.selectNetease(seq, candidate.id);
        } else if (candidate.backend === "lrclib") {
            root._backendQueue = ["lrclib"];
            root.tryNextBackend(seq);
        }
    }

    onActiveChanged: if (root.active) root.ensure()
    Component.onCompleted: root.ensure()

    LyricsFetcher {
        id: fetcher
        onEntryFound: (seq, entry) => {
            if (seq !== root.requestSeq || root.trackId !== root.attemptedId)
                return;
            root.store(root.trackId, entry);
            root.applyEntry(entry);
        }
        onFailed: (seq) => {
            if (seq === root.requestSeq && root.trackId === root.attemptedId)
                root.tryNextBackend(seq);
        }
        onOffline: (seq) => {
            if (seq === root.requestSeq)
                root._sawOffline = true;
        }
        onCandidateFound: (seq, candidate) => {
            if (seq === root.requestSeq)
                root.addCandidate(candidate);
        }
    }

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
