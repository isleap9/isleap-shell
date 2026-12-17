pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Active scope for the settings window: "" edits global config/tokens,
// a screen name edits that monitor's sparse overlays via per-screen proxies.
Singleton {
    id: root

    property string screen: ""
    readonly property var screens: (Quickshell.screens || []).map(s => String(s && s.name ? s.name : "")).filter(n => n.length > 0)
    readonly property bool isScreen: root.screen.length > 0

    readonly property var config: root.isScreen ? Config.forScreen(root.screen) : Config
    readonly property var tokens: Appearance.forScreen(root.screen)

    readonly property string configError: {
        const scopedConfig = root.config;
        return scopedConfig ? Config.screenError(root.screen) : "";
    }
    readonly property string tokenError: {
        const scopedTokens = root.tokens;
        return scopedTokens ? Appearance.screenError(root.screen) : "";
    }
    readonly property string error: {
        const messages = [];
        if (root.configError.length > 0)
            messages.push("config.json: " + root.configError);
        if (root.tokenError.length > 0)
            messages.push("tokens.json: " + root.tokenError);
        return messages.join("; ");
    }
    readonly property bool readOnly: root.isScreen && root.error.length > 0

    onScreenChanged: {
        if (root.screen.length > 0 && root.screens.indexOf(root.screen) === -1)
            root.screen = "";
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.screen.length > 0 && root.screens.indexOf(root.screen) === -1)
                root.screen = "";
        }
    }

    function select(name: string): void {
        const candidate = String(name || "");
        root.screen = root.screens.indexOf(candidate) !== -1 ? candidate : "";
    }

    function isGlobalOnly(kind: string, path: string): bool {
        return kind === "token" ? Appearance.isGlobalOnly(path) : Config.isGlobalOnly(path);
    }

    function isOverridden(kind: string, path: string): bool {
        if (kind === "token")
            return Appearance.hasTokenOverride(root.screen, path);
        if (!root.isScreen)
            return false;
        return Config.hasScreenOverride(root.screen, path);
    }

    function resetOverride(kind: string, path: string): void {
        if (kind === "token") {
            if (!root.isOverridden("token", path))
                return;
            Appearance.resetOption(root.screen, path);
            return;
        }
        if (!root.isScreen || !root.isOverridden("config", path))
            return;
        Config.resetScreenOption(root.screen, path);
    }

    function resetMonitor(): void {
        if (!root.isScreen)
            return;
        Config.resetScreen(root.screen);
        Appearance.resetScreen(root.screen);
    }

    function tokenValue(path: string): var {
        return Appearance.tokenValue(root.screen, path);
    }

    function setToken(path: string, value): bool {
        return Appearance.setToken(root.screen, path, value);
    }
}
