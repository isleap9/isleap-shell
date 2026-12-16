pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Battery / power state via UPower. Desktops without a battery report the
// power icon instead of a battery level.
Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool available: !!device
        && device.type === UPowerDeviceType.Battery
        && device.isPresent

    readonly property real percentage: available ? (device.percentage ?? 0) : 0
    readonly property int percent: Math.round(percentage * 100)
    readonly property bool onBattery: UPower.onBattery

    readonly property bool charging: {
        if (!available)
            return false;
        const state = device.state;
        return state === UPowerDeviceState.Charging
            || state === UPowerDeviceState.FullyCharged
            || state === UPowerDeviceState.PendingCharge;
    }

    readonly property string stateText: {
        if (!available)
            return "No battery";
        switch (device.state) {
        case UPowerDeviceState.Charging:
            return "Charging";
        case UPowerDeviceState.Discharging:
            return "On battery";
        case UPowerDeviceState.FullyCharged:
            return "Fully charged";
        case UPowerDeviceState.Empty:
            return "Empty";
        case UPowerDeviceState.PendingCharge:
            return "Pending charge";
        case UPowerDeviceState.PendingDischarge:
            return "Pending discharge";
        default:
            return "Unknown";
        }
    }

    readonly property int secondsRemaining: {
        if (!available)
            return 0;
        const value = charging ? device.timeToFull : device.timeToEmpty;
        return Math.max(0, Math.round(Number(value) || 0));
    }

    readonly property string timeText: {
        const total = root.secondsRemaining;
        if (total <= 0)
            return "";
        const hours = Math.floor(total / 3600);
        const minutes = Math.round((total % 3600) / 60);
        if (hours <= 0)
            return minutes + " min";
        return hours + " h " + minutes + " min";
    }

    readonly property bool healthAvailable: available && !!device.healthSupported
    readonly property int healthPercent: healthAvailable ? Math.round(device.healthPercentage || 0) : 0

    readonly property string icon: {
        if (!available)
            return "power";
        if (charging)
            return "battery_charging_full";
        if (percentage <= 0.1)
            return "battery_alert";
        if (percentage >= 0.9)
            return "battery_full";
        if (percentage >= 0.65)
            return "battery_5_bar";
        if (percentage >= 0.45)
            return "battery_4_bar";
        if (percentage >= 0.25)
            return "battery_3_bar";
        if (percentage >= 0.12)
            return "battery_2_bar";
        return "battery_1_bar";
    }
}
