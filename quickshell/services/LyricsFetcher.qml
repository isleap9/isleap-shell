import QtQuick
import Quickshell
import Quickshell.Io
import "LrcParser.js" as Lrc
import "LyricsFiles.js" as Files
import "LyricsRemote.js" as Remote

// Backend worker for Lyrics.qml: local .lrc listing/reading, LRCLIB and
// NetEase fetching, emitting entries/candidates tagged with the request seq.
QtObject {
    id: root

    property int _listSeq: 0
    property int _localSeq: 0
    property string _lyricsDir: ""
    property var _meta: ({})
    property int _neteaseSeq: 0
    property var _neteaseList: []
    property int _neteaseIndex: 0

    signal entryFound(int seq, var entry)
    signal failed(int seq)
    signal offline(int seq)
    signal candidateFound(int seq, var candidate)

    function makeEntry(backend, fields): var {
        return Object.assign({ backend: backend, instrumental: false, lines: [], synced: false, plainText: "", error: "" }, fields || {});
    }

    function buildLrclibEntry(data): var {
        if (!data)
            return null;
        if (data.instrumental)
            return root.makeEntry("lrclib", { instrumental: true });
        const syncedRaw = data.syncedLyrics || "";
        if (syncedRaw.length > 0) {
            const parsed = Lrc.parse(syncedRaw);
            if (parsed.length > 0)
                return root.makeEntry("lrclib", { lines: parsed, synced: true });
        }
        const plain = data.plainLyrics || "";
        if (plain.length > 0)
            return root.makeEntry("lrclib", { plainText: plain });
        return null;
    }

    function fetchLocal(seq: int, dir: string, artist: string, title: string, album: string, duration: int): void {
        if (dir.length === 0) {
            root.failed(seq);
            return;
        }
        root._lyricsDir = dir;
        root._meta = { artist: artist, title: title, album: album, duration: duration };
        root._listSeq = seq;
        localListProc.command = ["find", dir, "-maxdepth", "1", "-type", "f", "-iname", "*.lrc", "-printf", "%f\\n"];
        localListProc.running = true;
    }

    function handleLocalList(exitCode: int, text: string): void {
        const seq = root._listSeq;
        root._listSeq = 0;
        if (exitCode !== 0) {
            root.failed(seq);
            return;
        }
        const files = String(text || "").split(/\r?\n/).filter(line => line.trim().length > 0);
        const match = Files.findLocalFile(files, root._meta.artist || "", root._meta.title || "");
        if (match.length === 0) {
            root.failed(seq);
            return;
        }
        root.candidateFound(seq, {
            backend: "local", id: match, title: root._meta.title || "", artist: root._meta.artist || "",
            album: root._meta.album || "", duration: root._meta.duration || 0
        });
        root.readLocal(seq, root._lyricsDir, match);
    }

    function readLocal(seq: int, dir: string, filename: string): void {
        root._localSeq = seq;
        localFileView.path = dir + "/" + filename;
        localFileView.reload();
    }

    function handleLocalLoaded(): void {
        const seq = root._localSeq;
        root._localSeq = 0;
        let raw = "";
        try { raw = String(localFileView.text() || ""); } catch (error) { raw = ""; }
        const parsed = Lrc.parse(raw);
        if (parsed.length > 0)
            root.entryFound(seq, root.makeEntry("local", { lines: parsed, synced: true }));
        else if (raw.trim().length > 0)
            root.entryFound(seq, root.makeEntry("local", { plainText: raw.trim() }));
        else
            root.failed(seq);
    }

    function handleLocalFailed(): void {
        const seq = root._localSeq;
        root._localSeq = 0;
        root.failed(seq);
    }

    function fetchLrclib(seq: int, trackId: string, artist: string, title: string, album: string, duration: int): void {
        Remote.requestLrclib(artist, title, album, duration, result => {
            if (result.status === "offline")
                root.offline(seq);
            if (result.status === "ok") {
                const parsed = root.buildLrclibEntry(result.payload);
                if (parsed) {
                    root.candidateFound(seq, { backend: "lrclib", id: trackId, title: title, artist: artist, album: album, duration: duration });
                    root.entryFound(seq, parsed);
                    return;
                }
            }
            root.failed(seq);
        });
    }

    function fetchNetease(seq: int, title: string, artist: string): void {
        Remote.requestNeteaseSearch(title, artist, result => {
            if (result.status === "offline")
                root.offline(seq);
            if (result.status !== "ok" || result.songs.length === 0) {
                root.failed(seq);
                return;
            }
            const candidates = result.songs.map(item => ({
                backend: "netease", id: item.id, title: item.title, artist: item.artist, album: item.album, duration: item.duration
            }));
            root._neteaseSeq = seq;
            root._neteaseList = candidates;
            root._neteaseIndex = 0;
            for (const candidate of candidates)
                root.candidateFound(seq, candidate);
            root.tryNeteaseCandidate(seq);
        });
    }

    function tryNeteaseCandidate(seq: int): void {
        if (root._neteaseIndex >= root._neteaseList.length) {
            root.failed(seq);
            return;
        }
        root.loadNeteaseLyric(seq, root._neteaseList[root._neteaseIndex++].id);
    }

    function loadNeteaseLyric(seq: int, id: string): void {
        Remote.requestNeteaseLyric(id, result => {
            if (result.status === "offline")
                root.offline(seq);
            if (result.status !== "ok") {
                if (root._neteaseIndex < root._neteaseList.length)
                    root.tryNeteaseCandidate(seq);
                else
                    root.failed(seq);
                return;
            }
            if (result.instrumental) {
                root.entryFound(seq, root.makeEntry("netease", { instrumental: true }));
                return;
            }
            const parsedLines = Lrc.parse(result.lrc || "");
            if (parsedLines.length > 0) {
                root.entryFound(seq, root.makeEntry("netease", { lines: parsedLines, synced: true }));
            } else if (String(result.lrc || "").trim().length > 0) {
                root.entryFound(seq, root.makeEntry("netease", { plainText: String(result.lrc).trim() }));
            } else if (root._neteaseIndex < root._neteaseList.length) {
                root.tryNeteaseCandidate(seq);
            } else {
                root.failed(seq);
            }
        });
    }

    function selectLocal(seq: int, dir: string, filename: string): void {
        root.readLocal(seq, dir, filename);
    }

    function selectNetease(seq: int, id: string): void {
        root._neteaseList = [];
        root._neteaseIndex = 0;
        root.loadNeteaseLyric(seq, id);
    }

    property CommandProcess localListProc: CommandProcess {
        onCompleted: (exitCode, out, err) => root.handleLocalList(exitCode, out)
    }
    property FileView localFileView: FileView {
        path: ""
        blockLoading: true
        printErrors: false
        onLoaded: root.handleLocalLoaded()
        onLoadFailed: err => root.handleLocalFailed()
    }
}
