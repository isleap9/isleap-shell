pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Read/synchronise ~/.config/isleap-shell/cli.json for the CLI settings page.
// Unknown keys (workspace toggles, resizer rules) are read-only here and are
// preserved by scripts/cli-config-helper.py when the exposed fields are saved.
Singleton {
    id: root

    readonly property string helperPath: Quickshell.shellPath("scripts/cli-config-helper.py")
    readonly property string path: Config.configDir + "/cli.json"

    readonly property var raw: {
        const text = cliFile.text();
        if (!text)
            return ({});
        try {
            const parsed = JSON.parse(text);
            return (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({});
        } catch (error) {
            return ({});
        }
    }

    readonly property var themeSection: (raw.theme && typeof raw.theme === "object") ? raw.theme : ({})
    readonly property var wallpaperSection: (raw.wallpaper && typeof raw.wallpaper === "object") ? raw.wallpaper : ({})
    readonly property var recordSection: (raw.record && typeof raw.record === "object") ? raw.record : ({})

    readonly property string themePostHook: typeof themeSection.postHook === "string" ? themeSection.postHook : ""
    readonly property string wallpaperPostHook: typeof wallpaperSection.postHook === "string" ? wallpaperSection.postHook : ""
    readonly property var recordExtraArgs: Array.isArray(recordSection.extraArgs) ? recordSection.extraArgs.map(String) : []

    readonly property string recordExtraArgsText: {
        const args = root.recordExtraArgs;
        const quoted = [];
        for (let i = 0; i < args.length; i++) {
            const arg = args[i];
            quoted.push(/^[A-Za-z0-9_@%+=:,./-]+$/.test(arg) ? arg : "'" + arg.replace(/'/g, "'\\''") + "'");
        }
        return quoted.join(" ");
    }

    readonly property int toggleGroups: (raw.toggles && typeof raw.toggles === "object")
        ? Object.keys(raw.toggles).length : 0
    readonly property int resizerRules: (raw.resizer && Array.isArray(raw.resizer.rules))
        ? raw.resizer.rules.length : 0

    property var queue: []

    function setThemePostHook(value: string): void {
        root.enqueue("set-post-hook", ["theme", value]);
    }

    function setWallpaperPostHook(value: string): void {
        root.enqueue("set-post-hook", ["wallpaper", value]);
    }

    function setRecordExtraArgs(text: string): void {
        root.enqueue("set-record-args", [text]);
    }

    function reset(): void {
        root.enqueue("reset", []);
    }

    function enqueue(op: string, args): void {
        root.queue = root.queue.concat([{ op: op, args: args }]);
        root.pump();
    }

    function pump(): void {
        if (helperProc.running || root.queue.length === 0)
            return;
        const job = root.queue[0];
        root.queue = root.queue.slice(1);
        helperProc.command = ["python3", root.helperPath, job.op].concat(job.args);
        helperProc.running = true;
    }

    FileView {
        id: cliFile

        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    Process {
        id: helperProc

        command: []
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("CliConfig: helper failed with exit code " + exitCode);
            cliFile.reload();
            root.pump();
        }
    }
}
