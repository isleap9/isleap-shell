import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "bar"
import "../SettingsDefaults.js" as Defaults

// Bar settings container: edge and frame sizes, behaviour, modules,
// workspaces, active window, tray, popouts, clock, status icons and scroll
// actions. Per-monitor rows edit the active scope via SettingsScope.config;
// resetPage writes global defaults only in Global scope.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        // JsonObject properties cannot be reassigned as plain JS objects, so
        // deep-clone defaults and write every field through global Config in
        // one synchronous batch.
        const defaults = JSON.parse(JSON.stringify(Defaults.bar));
        Config.batchUpdate(() => {
            Config.bar.edge = defaults.edge;
            Config.bar.thickness = defaults.thickness;
            Config.bar.autoHide = defaults.autoHide;
            Config.bar.showOnHover = defaults.showOnHover;
            Config.bar.dragThreshold = defaults.dragThreshold;
            Config.bar.modules = defaults.modules.slice();
            Config.bar.disabled = defaults.disabled.slice();
            Config.bar.workspaceStyle = defaults.workspaceStyle;
            Config.bar.workspaceCount = defaults.workspaceCount;
            Config.bar.clockFormat = defaults.clockFormat;
            Config.bar.showDate = defaults.showDate;
            Config.bar.popouts.activeWindow = defaults.popouts.activeWindow;
            Config.bar.popouts.tray = defaults.popouts.tray;
            Config.bar.popouts.statusIcons = defaults.popouts.statusIcons;
            Config.bar.workspaces.activeIndicator = defaults.workspaces.activeIndicator;
            Config.bar.workspaces.activeTrail = defaults.workspaces.activeTrail;
            Config.bar.workspaces.occupiedBg = defaults.workspaces.occupiedBg;
            Config.bar.workspaces.showUnoccupied = defaults.workspaces.showUnoccupied;
            Config.bar.workspaces.perMonitor = defaults.workspaces.perMonitor;
            Config.bar.workspaces.showWindows = defaults.workspaces.showWindows;
            Config.bar.workspaces.maxWindowIcons = defaults.workspaces.maxWindowIcons;
            Config.bar.workspaces.showWindowsOnSpecialWorkspaces = defaults.workspaces.showWindowsOnSpecialWorkspaces;
            Config.bar.workspaces.displayType = defaults.workspaces.displayType;
            Config.bar.workspaces.specialDisplayType = defaults.workspaces.specialDisplayType;
            Config.bar.workspaces.label = defaults.workspaces.label;
            Config.bar.workspaces.occupiedLabel = defaults.workspaces.occupiedLabel;
            Config.bar.workspaces.activeLabel = defaults.workspaces.activeLabel;
            Config.bar.workspaces.capitalisation = defaults.workspaces.capitalisation;
            Config.bar.workspaces.workspaceIcons = defaults.workspaces.workspaceIcons.slice();
            Config.bar.workspaces.specialWorkspaceIcons = defaults.workspaces.specialWorkspaceIcons.slice();
            Config.bar.workspaces.windowIcons = defaults.workspaces.windowIcons.slice();
            Config.bar.workspaces.ignoredTags = defaults.workspaces.ignoredTags.slice();
            Config.bar.activeWindow.showTitle = defaults.activeWindow.showTitle;
            Config.bar.activeWindow.showOnHover = defaults.activeWindow.showOnHover;
            Config.bar.activeWindow.compact = defaults.activeWindow.compact;
            Config.bar.activeWindow.inverted = defaults.activeWindow.inverted;
            Config.bar.tray.background = defaults.tray.background;
            Config.bar.tray.recolour = defaults.tray.recolour;
            Config.bar.tray.compact = defaults.tray.compact;
            Config.bar.tray.iconSubs = defaults.tray.iconSubs.slice();
            Config.bar.tray.hiddenIcons = defaults.tray.hiddenIcons.slice();
            Config.bar.clock.background = defaults.clock.background;
            Config.bar.clock.showIcon = defaults.clock.showIcon;
            Config.bar.clock.showSeconds = defaults.clock.showSeconds;
            Config.bar.statusIcons = defaults.statusIcons.slice();
            Config.bar.statusDisabled = defaults.statusDisabled.slice();
            Config.bar.scrollActions.workspaces = defaults.scrollActions.workspaces;
            Config.bar.scrollActions.volume = defaults.scrollActions.volume;
            Config.bar.scrollActions.brightness = defaults.scrollActions.brightness;
            Config.appearance.frameThickness = Defaults.appearance.frameThickness;
            Config.appearance.frameRadius = Defaults.appearance.frameRadius;
        });
    }

    BarLayoutCard {
        Layout.fillWidth: true
    }

    BarBehaviourCard {
        Layout.fillWidth: true
    }

    BarModulesCard {
        Layout.fillWidth: true
    }

    BarWorkspacesCard {
        Layout.fillWidth: true
    }

    BarWorkspaceAdvancedCard {
        Layout.fillWidth: true
    }

    BarActiveWindowCard {
        Layout.fillWidth: true
    }

    BarTrayCard {
        Layout.fillWidth: true
    }

    BarTrayAdvancedCard {
        Layout.fillWidth: true
    }

    BarPopoutsCard {
        Layout.fillWidth: true
    }

    BarClockCard {
        Layout.fillWidth: true
    }

    BarStatusCard {
        Layout.fillWidth: true
    }

    BarScrollCard {
        Layout.fillWidth: true
    }
}
