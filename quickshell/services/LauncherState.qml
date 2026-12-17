pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "LauncherSearch.js" as Search

// Persistent launch frequencies for launcher app ordering. Kept in a small
// JSON state file instead of Caelestia's SQLite AppDb (no Qt SQL dependency).
Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/isleap-shell"
    readonly property string statePath: stateDir + "/launcher.json"

    property var frequencies: ({})
    property bool dirty: false
    property bool dirReady: false

    function frequencyOf(appId): int {
        const key = String(appId === undefined || appId === null ? "" : appId);
        const value = Number((root.frequencies || {})[key]);
        if (!isFinite(value) || value <= 0)
            return 0;
        return Math.floor(value);
    }

    function increment(appId): void {
        const key = String(appId === undefined || appId === null ? "" : appId);
        if (key === "")
            return;
        const next = {};
        const current = root.frequencies || {};
        const keys = Object.keys(current);
        for (let i = 0; i < keys.length; i++)
            next[keys[i]] = current[keys[i]];
        next[key] = (Number(next[key]) || 0) + 1;
        root.frequencies = next;
        root.dirty = true;
        if (root.dirReady)
            root.flush();
        else
            mkdirProc.running = true;
    }

    function flush(): void {
        if (!root.dirty)
            return;
        root.dirty = false;
        file.setText(Search.formatFrequencies(root.frequencies));
    }

    Component.onCompleted: {
        mkdirProc.running = true;
    }

    FileView {
        id: file

        path: root.statePath
        watchChanges: true
        blockLoading: true
        printErrors: false

        onLoaded: {
            root.frequencies = Search.parseFrequencies(file.text());
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.frequencies = ({});
        }
        onFileChanged: reload()
    }

    Process {
        id: mkdirProc

        command: ["mkdir", "-p", root.stateDir]

        onExited: (exitCode, exitStatus) => {
            root.dirReady = exitCode === 0;
            if (root.dirReady && root.dirty)
                root.flush();
        }
    }
}
