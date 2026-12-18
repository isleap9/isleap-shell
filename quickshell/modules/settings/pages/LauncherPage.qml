import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "launcher"
import "../SettingsDefaults.js" as Defaults

// Launcher settings container: opening behaviour, results, app library,
// prefix modes and the wallpaper grid picker. Scoped rows edit the active
// scope via SettingsScope.config; global-only rows bind Config directly.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        // JsonObject properties cannot be reassigned as plain JS objects, so
        // deep-clone defaults and apply every field through global Config in
        // one synchronous batch.
        const defaults = JSON.parse(JSON.stringify(Defaults.launcher));
        Config.batchUpdate(() => {
            Config.launcher.maxResults = defaults.maxResults;
            Config.launcher.showChips = defaults.showChips;
            Config.launcher.enabled = defaults.enabled;
            Config.launcher.showOnHover = defaults.showOnHover;
            Config.launcher.specialPrefix = defaults.specialPrefix;
            Config.launcher.enableDangerousActions = defaults.enableDangerousActions;
            Config.launcher.dragThreshold = defaults.dragThreshold;
            Config.launcher.vimKeybinds = defaults.vimKeybinds;
            Config.launcher.favouriteApps = defaults.favouriteApps;
            Config.launcher.hiddenApps = defaults.hiddenApps;
            Config.launcher.prefixes.actions = defaults.prefixes.actions;
            Config.launcher.prefixes.calc = defaults.prefixes.calc;
            Config.launcher.prefixes.emoji = defaults.prefixes.emoji;
            Config.launcher.useFuzzy.apps = defaults.useFuzzy.apps;
            Config.launcher.useFuzzy.actions = defaults.useFuzzy.actions;
            Config.launcher.useFuzzy.schemes = defaults.useFuzzy.schemes;
            Config.launcher.useFuzzy.variants = defaults.useFuzzy.variants;
            Config.launcher.useFuzzy.wallpapers = defaults.useFuzzy.wallpapers;
            Config.launcher.actions = defaults.actions;
            Config.launcher.wallpapers.dir = defaults.wallpapers.dir;
            Config.launcher.wallpapers.columns = defaults.wallpapers.columns;
            Config.launcher.wallpapers.rows = defaults.wallpapers.rows;
            Config.launcher.wallpapers.aspect = defaults.wallpapers.aspect;
            Config.launcher.wallpapers.showPalettePreview = defaults.wallpapers.showPalettePreview;
        });
        Wallpapers.refresh();
    }

    FilePicker {
        id: folderDialog
        title: "Choose wallpaper folder"
        folderMode: true
        filterLabel: "Folder"
        onAccepted: path => {
            Config.launcher.wallpapers.dir = path;
            Wallpapers.refresh();
        }
    }

    LauncherOpeningCard {
        Layout.fillWidth: true
    }

    LauncherResultsCard {
        Layout.fillWidth: true
    }

    LauncherAppLibraryCard {
        Layout.fillWidth: true
    }

    LauncherPrefixesCard {
        Layout.fillWidth: true
    }

    // LauncherActionsCard (custom shell actions) is added by the actions task.
    LauncherWallpaperCard {
        Layout.fillWidth: true
        onChooseFolderRequested: folderDialog.open()
    }
}
