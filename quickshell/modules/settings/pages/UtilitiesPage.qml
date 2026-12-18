import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "utilities"
import "../SettingsDefaults.js" as Defaults

// Utilities settings: general behaviour, quick toggles, VPN providers, game
// mode option overrides and status toasts. Per-monitor rows edit the active
// scope via SettingsScope.config; VPN, game mode and status toasts stay
// global-only and bind Config directly.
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
        const utilities = JSON.parse(JSON.stringify(Defaults.utilities));
        Config.batchUpdate(() => {
            Config.utilities.enabled = utilities.enabled;
            Config.utilities.showOnHover = utilities.showOnHover;
            Config.utilities.maxToasts = utilities.maxToasts;
            Config.utilities.cards.keepAwake = utilities.cards.keepAwake;
            Config.utilities.cards.recorder = utilities.cards.recorder;
            Config.utilities.cards.quickToggles = utilities.cards.quickToggles;
            Config.utilities.quickToggles = utilities.quickToggles;
            Config.utilities.vpn.enabled = utilities.vpn.enabled;
            Config.utilities.vpn.selectedProvider = utilities.vpn.selectedProvider;
            Config.utilities.vpn.providers = utilities.vpn.providers;
            Config.utilities.gameMode.options = utilities.gameMode.options;
            Config.utilities.toasts.fullscreen = utilities.toasts.fullscreen;
            Config.utilities.toasts.configLoaded = utilities.toasts.configLoaded;
            Config.utilities.toasts.chargingChanged = utilities.toasts.chargingChanged;
            Config.utilities.toasts.gameModeChanged = utilities.toasts.gameModeChanged;
            Config.utilities.toasts.dndChanged = utilities.toasts.dndChanged;
            Config.utilities.toasts.audioOutputChanged = utilities.toasts.audioOutputChanged;
            Config.utilities.toasts.audioInputChanged = utilities.toasts.audioInputChanged;
            Config.utilities.toasts.capsLockChanged = utilities.toasts.capsLockChanged;
            Config.utilities.toasts.numLockChanged = utilities.toasts.numLockChanged;
            Config.utilities.toasts.kbLayoutChanged = utilities.toasts.kbLayoutChanged;
            Config.utilities.toasts.kbLimit = utilities.toasts.kbLimit;
            Config.utilities.toasts.vpnChanged = utilities.toasts.vpnChanged;
            Config.utilities.toasts.nowPlaying = utilities.toasts.nowPlaying;
        });
    }

    UtilitiesGeneralCard {
        Layout.fillWidth: true
    }

    UtilitiesQuickTogglesCard {
        Layout.fillWidth: true
    }

    UtilitiesVpnCard {
        Layout.fillWidth: true
    }

    UtilitiesGameModeCard {
        Layout.fillWidth: true
    }

    UtilitiesToastsCard {
        Layout.fillWidth: true
    }
}
