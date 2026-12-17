pragma Singleton

import QtQuick
import Quickshell
import "ClipboardParse.js" as ClipboardParse
import "LauncherSearch.js" as Search

// Clipboard history provider backed by cliphist/wl-copy for the launcher's
// Clipboard chip. Degrades to an unavailable empty state when the tools are
// missing or fail.
Singleton {
    id: root

    property bool available: false
    property var entries: []
    property bool loading: false
    property string error: ""
    property bool _wantRefresh: false

    signal closeRequested()

    function normalizePreview(text): string {
        return String(text === undefined || text === null ? "" : text)
            .replace(/[\t\r\n]+/g, " ")
            .trim();
    }

    function refresh(): void {
        if (!root.available || root.loading) {
            root._wantRefresh = true;
            return;
        }
        root._wantRefresh = false;
        root.loading = true;
        root.error = "";
        listProc.command = ["cliphist", "list"];
        listProc.running = true;
    }

    function search(query: string, limit: int): var {
        const max = Math.max(1, limit || 1000);
        const needle = String(query === undefined || query === null ? "" : query);
        const scored = [];
        for (let i = 0; i < root.entries.length; i++) {
            const entry = root.entries[i];
            const preview = root.normalizePreview(entry.preview);
            const score = Search.scoreText(preview, needle, false);
            if (score < 0)
                continue;
            scored.push({ entry: entry, preview: preview, score: score, index: i });
        }
        scored.sort((a, b) => b.score - a.score || a.index - b.index);
        return scored.slice(0, max).map(item => ({
            kind: "clipboard",
            id: "clipboard:" + item.entry.id,
            appId: "",
            name: item.preview,
            description: "Clipboard",
            icon: "content_paste",
            iconImage: "",
            emoji: "",
            copyText: item.entry.preview,
            payload: item.entry,
            clipId: item.entry.id,
            favourite: false
        }));
    }

    function copy(entry): bool {
        if (!entry || !root.available)
            return false;
        const command = ClipboardParse.copyCommand(entry);
        if (!Array.isArray(command) || command.length < 3 || command[2] === "")
            return false;
        Quickshell.execDetached(command);
        root.closeRequested();
        return true;
    }

    function remove(entry): bool {
        if (!entry || !root.available || deleteProc.running)
            return false;
        deleteProc.command = ClipboardParse.deleteCommand(entry);
        deleteProc.running = true;
        return true;
    }

    CommandProcess {
        id: probe
        running: true
        command: ["sh", "-c", "command -v cliphist >/dev/null 2>&1 && command -v wl-copy >/dev/null 2>&1 && printf 'clipboard\\n'"]
        onCompleted: (exitCode, stdout, stderr) => {
            root.available = exitCode === 0 && String(stdout || "").indexOf("clipboard") >= 0;
            if (root.available && root._wantRefresh)
                root.refresh();
        }
    }

    CommandProcess {
        id: listProc
        onCompleted: (exitCode, stdout, stderr) => {
            root.loading = false;
            if (exitCode === 0) {
                root.entries = ClipboardParse.parseList(stdout);
                root.error = "";
            } else {
                root.error = String(stderr || stdout || "Failed to read clipboard history").trim();
            }
            if (root._wantRefresh)
                root.refresh();
        }
    }

    CommandProcess {
        id: deleteProc
        onCompleted: (exitCode, stdout, stderr) => {
            if (exitCode !== 0) {
                if (root.error === "")
                    root.error = String(stderr || stdout || "Failed to delete clipboard entry").trim();
            }
            root.refresh();
        }
    }
}
