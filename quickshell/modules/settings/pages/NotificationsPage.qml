import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "notifications"
import "../SettingsDefaults.js" as Defaults

// Notification settings: toast corner, timeout and DND, global popup policy
// and per-monitor sidebar grouping/gestures. Scoped rows edit the active scope
// via SettingsScope.config; timeout, DND and policy stay global-only and bind
// Config directly.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.notifications.position = Defaults.notifications.position;
            Config.notifications.timeoutMs = Defaults.notifications.timeoutMs;
            Config.notifications.doNotDisturb = Defaults.notifications.doNotDisturb;
            Config.notifications.expire = Defaults.notifications.expire;
            Config.notifications.fullscreen = Defaults.notifications.fullscreen;
            Config.notifications.fullscreenExpireTimeout = Defaults.notifications.fullscreenExpireTimeout;
            Config.notifications.actionOnClick = Defaults.notifications.actionOnClick;
            Config.notifications.clearThreshold = Defaults.notifications.clearThreshold;
            Config.notifications.expandThreshold = Defaults.notifications.expandThreshold;
            Config.notifications.groupPreviewNum = Defaults.notifications.groupPreviewNum;
            Config.notifications.openExpanded = Defaults.notifications.openExpanded;
        });
    }

    NotificationToastCard {
        Layout.fillWidth: true
    }

    NotificationPolicyCard {
        Layout.fillWidth: true
    }

    NotificationGroupingCard {
        Layout.fillWidth: true
    }
}
