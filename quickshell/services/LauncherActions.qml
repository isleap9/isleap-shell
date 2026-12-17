pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "LauncherActions.js" as Actions
import "LauncherSearch.js" as Search

// Action provider for the launcher: normalizes configured/default actions,
// searches them with the shared matcher and executes autocomplete/setMode/
// command actions.
Singleton {
    id: root

    readonly property var actions: Actions.normalizeActions(
        Config.launcher.actions ?? [],
        Config.launcher.enableDangerousActions,
        Cli.runner
    )

    signal autocompleteRequested(string text)
    signal closeRequested()

    function search(query: string, fuzzy: bool, limit: int): var {
        const max = Math.max(1, limit || 1000);
        const needle = String(query === undefined || query === null ? "" : query);
        const scored = [];
        for (const action of root.actions) {
            const score = Search.scoreFields(
                [{ text: Actions.actionQueryText(action), weight: 1 }],
                needle,
                fuzzy
            );
            if (score >= 0)
                scored.push({ action: action, score: score });
        }
        scored.sort((a, b) => b.score - a.score || a.action.name.localeCompare(b.action.name));
        return scored.slice(0, max).map(item => {
            const action = item.action;
            return {
                kind: "action",
                id: action.id,
                appId: "",
                name: action.name,
                description: action.description,
                icon: action.icon,
                iconImage: "",
                emoji: "",
                copyText: "",
                payload: action,
                favourite: false
            };
        });
    }

    function execute(action): bool {
        if (!action)
            return false;
        const command = Array.isArray(action.command)
            ? Array.from(action.command).map(value => String(value))
            : [];
        const mode = Actions.actionMode(command);
        if (mode.type === "autocomplete") {
            const text = Actions.autocompleteText(Search.actionPrefix(Config), mode.sub);
            if (text !== "")
                root.autocompleteRequested(text);
            return true;
        }
        if (mode.type === "setMode") {
            root.closeRequested();
            DarkMode.setDark(mode.mode === "dark");
            return true;
        }
        if (mode.type === "exec") {
            root.closeRequested();
            if (!SessionManager.exec(command))
                Quickshell.execDetached(command);
            return true;
        }
        return false;
    }
}
