pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "LauncherSearch.js" as Search
import "SchemeParse.js" as SchemeParse

// Colour-scheme and Material 3 variant data for the launcher pickers. Reads
// the available schemes and current selection through the isleap CLI after
// probing its executable so a missing checkout/CLI degrades without warnings.
Singleton {
    id: root

    property var schemes: []
    property string currentName: ""
    property string currentFlavour: ""
    property string currentVariant: ""
    property string error: ""
    property bool loading: false
    property int _pending: 0
    property int _activeRequest: 0
    property int _probeRequest: 0
    property int _listRequest: 0
    property int _currentRequest: 0

    signal closeRequested()

    function refresh(): void {
        if (root.loading)
            return;
        root.loading = true;
        root.error = "";
        root._pending = 0;
        root._activeRequest += 1;
        guard.restart();
        root._probeRequest = root._activeRequest;
        probeProc.command = ["sh", "-c", "test -x \"$1\"", "sh", Cli.runner];
        probeProc.running = true;
    }

    function finishOne(): void {
        root._pending = Math.max(0, root._pending - 1);
        if (root._pending === 0) {
            root.loading = false;
            guard.stop();
        }
    }

    function searchSchemes(query: string, fuzzy: bool, limit: int): var {
        const max = Math.max(1, limit || 1000);
        const needle = String(query === undefined || query === null ? "" : query);
        const scored = [];
        for (const scheme of root.schemes) {
            const score = Search.scoreFields([
                { text: scheme.name, weight: 0.9 },
                { text: scheme.flavour, weight: 0.1 }
            ], needle, fuzzy);
            if (score < 0)
                continue;
            const current = scheme.name === root.currentName && scheme.flavour === root.currentFlavour;
            scored.push({ scheme: scheme, score: score, current: current });
        }
        scored.sort((a, b) => b.score - a.score
            || (a.scheme.name + a.scheme.flavour).localeCompare(b.scheme.name + b.scheme.flavour));
        return scored.slice(0, max).map(item => ({
            kind: "scheme",
            id: "scheme:" + item.scheme.name + ":" + item.scheme.flavour,
            appId: "",
            name: item.scheme.flavour,
            description: item.scheme.name,
            icon: "palette",
            iconImage: "",
            emoji: "",
            copyText: "",
            payload: item.scheme,
            colours: item.scheme.colours,
            schemeName: item.scheme.name,
            flavour: item.scheme.flavour,
            current: item.current,
            favourite: false
        }));
    }

    function searchVariants(query: string, fuzzy: bool, limit: int): var {
        const max = Math.max(1, limit || 1000);
        const needle = String(query === undefined || query === null ? "" : query);
        const source = SchemeParse.variantsList();
        const scored = [];
        for (let i = 0; i < source.length; i++) {
            const item = source[i];
            const score = Search.scoreText(item.name, needle, fuzzy);
            if (score < 0)
                continue;
            scored.push({ item: item, score: score, index: i });
        }
        scored.sort((a, b) => b.score - a.score || a.index - b.index);
        return scored.slice(0, max).map(entry => {
            const item = entry.item;
            return {
                kind: "variant",
                id: "variant:" + item.variant,
                appId: "",
                name: item.name,
                description: item.description,
                icon: item.icon,
                iconImage: "",
                emoji: "",
                copyText: "",
                payload: item,
                variant: item.variant,
                current: item.variant === root.currentVariant,
                favourite: false
            };
        });
    }

    function applyScheme(row): bool {
        if (!row)
            return false;
        const name = String(row.schemeName || "");
        const flavour = String(row.flavour || "");
        if (name === "" || flavour === "")
            return false;
        Quickshell.execDetached([Cli.runner, "scheme", "set", "-n", name, "-f", flavour]);
        root.closeRequested();
        return true;
    }

    function applyVariant(row): bool {
        if (!row)
            return false;
        const variant = String(row.variant || "");
        if (variant === "")
            return false;
        Quickshell.execDetached([Cli.runner, "scheme", "set", "-v", variant]);
        root.closeRequested();
        return true;
    }

    Timer {
        id: guard
        interval: 5000
        repeat: false
        onTriggered: {
            if (!root.loading)
                return;
            root._activeRequest += 1;
            root._pending = 0;
            root.loading = false;
            if (probeProc.running)
                probeProc.running = false;
            if (listProc.running)
                listProc.running = false;
            if (currentProc.running)
                currentProc.running = false;
            if (root.error === "")
                root.error = "Scheme request timed out";
        }
    }

    CommandProcess {
        id: probeProc
        onCompleted: (exitCode, stdout, stderr) => {
            if (root._probeRequest !== root._activeRequest || !root.loading)
                return;
            const failure = SchemeParse.probeFailure(exitCode);
            if (failure !== "") {
                root._pending = 0;
                root.loading = false;
                guard.stop();
                root.error = failure;
                return;
            }
            root._pending = 2;
            root._listRequest = root._activeRequest;
            root._currentRequest = root._activeRequest;
            listProc.command = [Cli.runner, "scheme", "list"];
            currentProc.command = [Cli.runner, "scheme", "get", "-n", "-f", "-v"];
            listProc.running = true;
            currentProc.running = true;
        }
    }

    CommandProcess {
        id: listProc
        onCompleted: (exitCode, stdout, stderr) => {
            if (root._listRequest !== root._activeRequest || !root.loading)
                return;
            if (exitCode === 0) {
                const parsed = SchemeParse.parseList(stdout);
                if (parsed.length > 0)
                    root.schemes = parsed;
                else if (root.error === "")
                    root.error = "No schemes found";
            } else if (root.error === "") {
                root.error = SchemeParse.failureMessage(exitCode, stdout, stderr, "Scheme list failed");
            }
            root.finishOne();
        }
    }

    CommandProcess {
        id: currentProc
        onCompleted: (exitCode, stdout, stderr) => {
            if (root._currentRequest !== root._activeRequest || !root.loading)
                return;
            if (exitCode === 0) {
                const current = SchemeParse.parseCurrent(stdout);
                root.currentName = current.name;
                root.currentFlavour = current.flavour;
                root.currentVariant = current.variant;
            } else if (root.error === "") {
                root.error = SchemeParse.failureMessage(exitCode, stdout, stderr, "Scheme info failed");
            }
            root.finishOne();
        }
    }

    Connections {
        target: Config.appearance
        function onSchemeNameChanged(): void { root.refresh(); }
        function onSchemeFlavourChanged(): void { root.refresh(); }
        function onSchemeTypeChanged(): void { root.refresh(); }
    }
}
