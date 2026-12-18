import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Global volume and brightness step sizes plus the volume ceiling. Steppers
// edit percentages while Config stores fractions.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    title: "Input increments"
    subtitle: "Step sizes for volume and brightness changes plus the volume ceiling, shown as percentages and stored as fractions."

    SettingRow {
        Layout.fillWidth: true
        label: "Audio volume step"
        description: "Volume adjustment step used by the OSD volume slider and audio increment/decrement controls, shown as a percentage. Stored as a fraction (10% = 0.10)."

        SettingStepper {
            from: 1
            to: 50
            step: 1
            decimals: 0
            suffix: "%"
            value: Math.round((Number(Config.services.audioIncrement) || 0) * 100)
            onChanged: value => {
                const percent = Math.round(Number(value));
                if (isFinite(percent) && percent >= 1 && percent <= 50)
                    Config.services.audioIncrement = percent / 100;
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Brightness step"
        description: "Brightness adjustment step used by the OSD brightness slider and brightness increment/decrement controls, shown as a percentage. Stored as a fraction (10% = 0.10)."

        SettingStepper {
            from: 1
            to: 50
            step: 1
            decimals: 0
            suffix: "%"
            value: Math.round((Number(Config.services.brightnessIncrement) || 0) * 100)
            onChanged: value => {
                const percent = Math.round(Number(value));
                if (isFinite(percent) && percent >= 1 && percent <= 50)
                    Config.services.brightnessIncrement = percent / 100;
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Maximum volume"
        description: "Maximum volume available from the OSD volume slider, shown as a percentage. Values above 100% boost audio; stored as a fraction (100% = 1.0)."

        SettingStepper {
            from: 50
            to: 200
            step: 5
            decimals: 0
            suffix: "%"
            value: Math.round((Number(Config.services.maxVolume) || 0) * 100)
            onChanged: value => {
                const percent = Math.round(Number(value));
                if (isFinite(percent) && percent >= 50 && percent <= 200)
                    Config.services.maxVolume = percent / 100;
            }
        }
    }
}
