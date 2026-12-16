pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Material roles loaded from matugen's ~/.local/state/isleap-shell/colors.json.
// Falls back to Appearance.fallback until the file exists or when a role is
// missing. The FileView watches the file so palette changes apply live.
Singleton {
    id: root

    readonly property string colorsPath: Quickshell.env("HOME") + "/.local/state/isleap-shell/colors.json"

    FileView {
        id: colorsFile
        path: root.colorsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    readonly property var data: {
        const raw = colorsFile.text();
        if (!raw)
            return ({});
        try {
            const parsed = JSON.parse(raw);
            return (parsed && typeof parsed === "object") ? parsed : ({});
        } catch (e) {
            return ({});
        }
    }

    function role(name: string, fallback: color): color {
        const value = data ? data[name] : undefined;
        return (typeof value === "string" && value.length > 0) ? value : fallback;
    }

    readonly property color primary: role("primary", Appearance.fallback.primary)
    readonly property color on_primary: role("on_primary", Appearance.fallback.on_primary)
    readonly property color primary_container: role("primary_container", Appearance.fallback.primary_container)
    readonly property color on_primary_container: role("on_primary_container", Appearance.fallback.on_primary_container)

    readonly property color secondary: role("secondary", Appearance.fallback.secondary)
    readonly property color on_secondary: role("on_secondary", Appearance.fallback.on_secondary)
    readonly property color secondary_container: role("secondary_container", Appearance.fallback.secondary_container)
    readonly property color on_secondary_container: role("on_secondary_container", Appearance.fallback.on_secondary_container)

    readonly property color tertiary: role("tertiary", Appearance.fallback.tertiary)
    readonly property color on_tertiary: role("on_tertiary", Appearance.fallback.on_tertiary)
    readonly property color tertiary_container: role("tertiary_container", Appearance.fallback.tertiary_container)
    readonly property color on_tertiary_container: role("on_tertiary_container", Appearance.fallback.on_tertiary_container)

    readonly property color error: role("error", Appearance.fallback.error)
    readonly property color on_error: role("on_error", Appearance.fallback.on_error)
    readonly property color error_container: role("error_container", Appearance.fallback.error_container)
    readonly property color on_error_container: role("on_error_container", Appearance.fallback.on_error_container)

    readonly property color surface: role("surface", Appearance.fallback.surface)
    readonly property color surface_dim: role("surface_dim", Appearance.fallback.surface_dim)
    readonly property color surface_bright: role("surface_bright", Appearance.fallback.surface_bright)
    readonly property color surface_container_lowest: role("surface_container_lowest", Appearance.fallback.surface_container_lowest)
    readonly property color surface_container_low: role("surface_container_low", Appearance.fallback.surface_container_low)
    readonly property color surface_container: role("surface_container", Appearance.fallback.surface_container)
    readonly property color surface_container_high: role("surface_container_high", Appearance.fallback.surface_container_high)
    readonly property color surface_container_highest: role("surface_container_highest", Appearance.fallback.surface_container_highest)

    readonly property color on_surface: role("on_surface", Appearance.fallback.on_surface)
    readonly property color on_surface_variant: role("on_surface_variant", Appearance.fallback.on_surface_variant)
    readonly property color outline: role("outline", Appearance.fallback.outline)
    readonly property color outline_variant: role("outline_variant", Appearance.fallback.outline_variant)

    readonly property color inverse_surface: role("inverse_surface", Appearance.fallback.inverse_surface)
    readonly property color inverse_on_surface: role("inverse_on_surface", Appearance.fallback.inverse_on_surface)
    readonly property color inverse_primary: role("inverse_primary", Appearance.fallback.inverse_primary)
    readonly property color scrim: role("scrim", Appearance.fallback.scrim)
    readonly property color shadow: role("shadow", Appearance.fallback.shadow)
}
