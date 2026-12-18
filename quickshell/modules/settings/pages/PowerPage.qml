import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors
import "../SettingsDefaults.js" as Defaults

// Power settings: idle inhibition and timeouts plus battery warning levels.
// Global-only values read and write Config directly.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    property var _resetSteps: []
    property int _resetStep: 0

    component SectionLabel: Text {
        Layout.fillWidth: true
        color: Colors.on_surface
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.body
        font.weight: root.screenTokens.fonts.weightMedium
    }

    component SectionCaption: Text {
        Layout.fillWidth: true
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }

    Timer {
        id: resetTimer
        interval: 25
        repeat: true
        onTriggered: {
            if (root._resetStep >= root._resetSteps.length) {
                resetTimer.stop();
                return;
            }
            const step = root._resetSteps[root._resetStep++];
            step();
        }
    }

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        // JsonObject properties cannot be reassigned as plain JS objects, so
        // deep-clone the defaults and assign each field through global Config.
        // Config's FileView saves the adapter on every property change, so
        // space the writes across event-loop ticks to avoid losing fields to
        // overlapping save/reload operations.
        const idle = JSON.parse(JSON.stringify(Defaults.general.idle));
        const battery = JSON.parse(JSON.stringify(Defaults.general.battery));
        root._resetSteps = [
            () => { Config.general.idle.lockBeforeSleep = idle.lockBeforeSleep; },
            () => { Config.general.idle.inhibitWhenAudio = idle.inhibitWhenAudio; },
            () => { Config.general.idle.inhibitWhenCharging = idle.inhibitWhenCharging; },
            () => { Config.general.idle.timeouts = idle.timeouts; },
            () => { Config.general.battery.criticalLevel = battery.criticalLevel; },
            () => { Config.general.battery.warnLevels = battery.warnLevels; }
        ];
        root._resetStep = 0;
        resetTimer.restart();
    }

    Card {
        Layout.fillWidth: true
        title: "Idle"
        subtitle: "Global idle inhibition, sleep locking and idle timeout actions."

        SettingRow {
            Layout.fillWidth: true
            label: "Inhibit when audio plays"
            description: "Prevent idle timeouts while audio is playing."

            M3Switch {
                checked: Config.general.idle.inhibitWhenAudio
                onToggled: checked => Config.general.idle.inhibitWhenAudio = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Inhibit when charging"
            description: "Prevent idle timeouts while the device is charging."

            M3Switch {
                checked: Config.general.idle.inhibitWhenCharging
                onToggled: checked => Config.general.idle.inhibitWhenCharging = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Lock before sleep"
            description: "Lock the session before the system suspends."

            M3Switch {
                checked: Config.general.idle.lockBeforeSleep
                onToggled: checked => Config.general.idle.lockBeforeSleep = checked
            }
        }

        SectionLabel { text: "Idle timeouts" }
        SectionCaption { text: "Actions run after the configured idle seconds. Action fields accept a command string or comma/newline separated argv tokens; empty return actions disable the return command." }

        IdleTimeoutsEditor {
            Layout.fillWidth: true
            value: Config.general.idle.timeouts
            onEdited: list => Config.general.idle.timeouts = list
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Battery"
        subtitle: "Global battery warning notifications and critical battery threshold."

        SettingRow {
            Layout.fillWidth: true
            label: "Critical battery level"
            description: "Battery percentage treated as the critical level."

            SettingStepper {
                from: 0
                to: 100
                step: 1
                suffix: "%"
                value: Config.general.battery.criticalLevel
                onChanged: value => Config.general.battery.criticalLevel = Math.round(value)
            }
        }

        SectionLabel { text: "Warning levels" }
        SectionCaption { text: "Notifications shown when the battery drops to each percentage. Critical warnings stay visible and use the alert styling." }

        BatteryWarnLevelsEditor {
            Layout.fillWidth: true
            value: Config.general.battery.warnLevels
            onEdited: list => Config.general.battery.warnLevels = list
        }
    }
}
