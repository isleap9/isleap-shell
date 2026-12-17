pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.services
import "../services/BatteryWarn.js" as Warn

// Low-battery warnings and the critical-level hibernate countdown.
Singleton {
    id: root

    property real lastPercentage: 100

    function handleBatteryWarnings(): void {
        if (!Battery.available)
            return;
        const percentage = Battery.percentage * 100;
        if (!Battery.onBattery) {
            root.lastPercentage = percentage;
            return;
        }
        if (root.lastPercentage >= 0) {
            const level = Warn.crossedWarnLevel(root.lastPercentage, percentage, Config.general.battery.warnLevels);
            if (level) {
                Toaster.toast(level.title || "Battery warning",
                    level.message || "Battery level is low",
                    level.icon || "battery_android_alert",
                    level.critical ? "error" : "warning");
            }
        }
        if (!hibernateTimer.running && percentage <= Config.general.battery.criticalLevel) {
            Toaster.toast("Hibernating in 5 seconds", "Hibernating to prevent data loss", "battery_android_alert", "error");
            hibernateTimer.start();
        }
        root.lastPercentage = percentage;
    }

    Connections {
        target: Battery

        function onOnBatteryChanged(): void {
            if (!Battery.available)
                return;
            if (Battery.onBattery) {
                if (Config.utilities.toasts.chargingChanged)
                    Toaster.toast("Charger unplugged", "Battery is discharging", "power_off");
                root.handleBatteryWarnings();
            } else {
                if (Config.utilities.toasts.chargingChanged)
                    Toaster.toast("Charger plugged in", "Battery is charging", "power");
                root.lastPercentage = 100;
            }
        }

        function onAvailableChanged(): void {
            if (!Battery.available) {
                hibernateTimer.stop();
                root.lastPercentage = 100;
                return;
            }
            root.handleBatteryWarnings();
        }

        function onPercentageChanged(): void {
            root.handleBatteryWarnings();
        }
    }

    Timer {
        id: hibernateTimer
        interval: 5000
        repeat: false
        onTriggered: SessionManager.hibernate()
    }
}
