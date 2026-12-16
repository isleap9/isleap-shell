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
