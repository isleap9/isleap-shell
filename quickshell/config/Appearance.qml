pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "ScreenConfig.js" as ScreenConfig
import "Tokens.js" as Tokens

// Design tokens: radii, spacing, typography, motion and fallback colors.
// Colors.qml overrides the palette with matugen output when available.
Singleton {
    id: root

    // Fallback Material 3 dark palette (seed: violet wallpaper, section 4).
    readonly property QtObject fallback: QtObject {
        readonly property color primary: "#D0BCFF"
        readonly property color on_primary: "#381E72"
        readonly property color primary_container: "#4F378B"
        readonly property color on_primary_container: "#EADDFF"

        readonly property color secondary: "#CCC2DC"
        readonly property color on_secondary: "#332D41"
        readonly property color secondary_container: "#4A4458"
        readonly property color on_secondary_container: "#E8DEF8"

        readonly property color tertiary: "#EFB8C8"
        readonly property color on_tertiary: "#492532"
        readonly property color tertiary_container: "#633B48"
        readonly property color on_tertiary_container: "#FFD8E4"

        readonly property color error: "#F2B8B5"
        readonly property color on_error: "#601410"
        readonly property color error_container: "#8C1D18"
        readonly property color on_error_container: "#F9DEDC"

        readonly property color surface: "#141218"
        readonly property color surface_dim: "#141218"
        readonly property color surface_bright: "#3B383E"
        readonly property color surface_container_lowest: "#0F0D13"
        readonly property color surface_container_low: "#1D1B20"
        readonly property color surface_container: "#211F26"
        readonly property color surface_container_high: "#2B2930"
        readonly property color surface_container_highest: "#36343B"

        readonly property color on_surface: "#E6E0E9"
        readonly property color on_surface_variant: "#CAC4D0"
        readonly property color outline: "#938F99"
        readonly property color outline_variant: "#49454F"

        readonly property color inverse_surface: "#E6E0E9"
        readonly property color inverse_on_surface: "#322F35"
        readonly property color inverse_primary: "#6750A4"
        readonly property color scrim: "#000000"
        readonly property color shadow: "#000000"
    }

    property var _screenLayers: ({})
    property var _screenRoots: ({})

    readonly property var _globalRoot: Tokens.makeRoot(tokenLayer, tokenLayer, Config.forScreen(""))
    readonly property var radii: root._globalRoot.radii
    readonly property var spacing: root._globalRoot.spacing
    readonly property var fonts: root._globalRoot.fonts
    readonly property var anim: root._globalRoot.anim
    readonly property string loadError: tokenLayer.loadError

    function _ensureTokenLayer(name: string): var {
        if (root._screenLayers[name])
            return root._screenLayers[name];
        const layerPath = Config.configDir + "/monitors/" + name + "/tokens.json";
        const layer = tokenLayerComponent.createObject(root, { path: layerPath });
        if (!layer)
            return null;
        root._screenLayers[name] = layer;
        return layer;
    }

    function forScreen(screenName): var {
        if (typeof screenName === "string" && screenName.length === 0)
            return root._globalRoot;
        if (!ScreenConfig.isValidScreenName(screenName)) {
            if (root._screenRoots._invalid)
                return root._screenRoots._invalid;
            const fallback = Tokens.makeRoot(tokenLayer, null, Config.forScreen(""), root._globalRoot.anim);
            root._screenRoots._invalid = fallback;
            return fallback;
        }
        if (root._screenRoots[screenName])
            return root._screenRoots[screenName];
        const layer = root._ensureTokenLayer(screenName);
        const entry = Tokens.makeRoot(tokenLayer, layer, Config.forScreen(screenName), root._globalRoot.anim);
        root._screenRoots[screenName] = entry;
        return entry;
    }

    function screenError(screenName): string {
        if (typeof screenName === "string" && screenName.length === 0)
            return root.loadError;
        if (!ScreenConfig.isValidScreenName(screenName))
            return "invalid screen name";
        const layer = root._screenLayers[screenName];
        return layer ? String(layer.loadError ?? "") : "";
    }

    function tokenValue(screenName: string, dottedPath: string): var {
        const path = String(dottedPath ?? "");
        if (typeof screenName !== "string" || screenName.length === 0)
            return Tokens.resolveValue(path, tokenLayer.overrides, null, false);
        if (!ScreenConfig.isValidScreenName(screenName))
            return Tokens.resolveValue(path, tokenLayer.overrides, null, false);
        const layer = root._ensureTokenLayer(screenName);
        return Tokens.resolveValue(path, tokenLayer.overrides, layer ? layer.overrides : null, true);
    }

    function setToken(screenName: string, dottedPath: string, value): bool {
        const path = String(dottedPath ?? "");
        if (typeof screenName !== "string" || !Tokens.validValue(path, value))
            return false;
        if (screenName.length === 0) {
            if (String(tokenLayer.loadError ?? "").length > 0)
                return false;
            const current = tokenLayer.overrides && typeof tokenLayer.overrides === "object" ? tokenLayer.overrides : {};
            tokenLayer.writeOverrides(Tokens.setAtPath(current, path, value));
            return true;
        }
        if (!ScreenConfig.isValidScreenName(screenName) || Tokens.isGlobalOnly(path))
            return false;
        const layer = root._ensureTokenLayer(screenName);
        if (!layer || String(layer.loadError ?? "").length > 0)
            return false;
        const current = layer.overrides && typeof layer.overrides === "object" ? layer.overrides : {};
        layer.writeOverrides(Tokens.setAtPath(current, path, value));
        return true;
    }

    function hasTokenOverride(screenName: string, dottedPath: string): bool {
        if (typeof screenName !== "string")
            return false;
        const path = String(dottedPath ?? "");
        if (path.length === 0)
            return false;
        if (screenName.length === 0)
            return Tokens.hasOverride(tokenLayer.overrides, path);
        if (!ScreenConfig.isValidScreenName(screenName) || Tokens.isGlobalOnly(path))
            return false;
        const layer = root._screenLayers[screenName];
        if (!layer || String(layer.loadError ?? "").length > 0)
            return false;
        return Tokens.hasOverride(layer.overrides, path);
    }

    function resetOption(screenName, dottedPath): void {
        if (typeof screenName !== "string")
            return;
        let layer = tokenLayer;
        if (screenName.length > 0) {
            if (!ScreenConfig.isValidScreenName(screenName))
                return;
            layer = root._screenLayers[screenName];
            if (!layer)
                return;
        }
        if (!layer || String(layer.loadError ?? "").length > 0)
            return;
        const current = layer.overrides && typeof layer.overrides === "object" ? layer.overrides : {};
        layer.writeOverrides(Tokens.deleteAtPath(current, String(dottedPath ?? "")));
    }

    function resetScreen(screenName): void {
        if (typeof screenName !== "string")
            return;
        let layer = tokenLayer;
        if (screenName.length > 0) {
            if (!ScreenConfig.isValidScreenName(screenName))
                return;
            layer = root._screenLayers[screenName];
            if (!layer)
                return;
        }
        if (!layer || String(layer.loadError ?? "").length > 0)
            return;
        layer.writeOverrides({});
    }

    function isGlobalOnly(dottedPath): bool {
        return Tokens.isGlobalOnly(String(dottedPath ?? ""));
    }

    SparseJsonLayer {
        id: tokenLayer
        path: Config.configDir + "/tokens.json"
    }

    // Per-screen overrides use SparseJsonLayer.qml at monitors/<screen>/tokens.json.
    Component {
        id: tokenLayerComponent
        SparseJsonLayer {}
    }
}
