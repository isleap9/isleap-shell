import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Language & Region settings: UI language note, unit preferences and clock
// format. Global-only values read directly from Config.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    readonly property var weatherUnitOptions: [
        { value: "auto", label: "Auto" },
        { value: "celsius", label: "Celsius (°C)" },
        { value: "fahrenheit", label: "Fahrenheit (°F)" },
        { value: "kelvin", label: "Kelvin (K)" }
    ]

    readonly property var dataUnitOptions: [
        { value: "binary", label: "Binary (KiB, MiB)" },
        { value: "decimal", label: "Decimal (KB, MB)" }
    ]

    readonly property var clockFormatOptions: [
        { value: "auto", label: "Auto (system locale)" },
        { value: "twelveHour", label: "12-hour" },
        { value: "twentyFourHour", label: "24-hour" }
    ]

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.services.weatherUnits = Defaults.services.weatherUnits;
            Config.services.dataUnits = Defaults.services.dataUnits;
            Config.services.clockFormat = Defaults.services.clockFormat;
        });
    }

    Card {
        Layout.fillWidth: true
        title: "Language"
        subtitle: "Interface language preference."

        SettingRow {
            Layout.fillWidth: true
            label: "UI language"
            description: "English only — translation infrastructure is not part of this shell yet."
            enabled: false

            Text {
                text: "English only"
                color: Colors.on_surface_variant
                font.family: root.screenTokens.fonts.ui
                font.pixelSize: root.screenTokens.fonts.secondary
                font.weight: root.screenTokens.fonts.weightMedium
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Units & time"
        subtitle: "Units used by weather, storage and network readouts, and the clock format followed by clock widgets."

        SettingRow {
            Layout.fillWidth: true
            label: "Weather units"
            description: "Temperature unit for weather readouts. Auto follows the dashboard weather preference."

            SettingDropdown {
                implicitWidth: 200
                options: root.weatherUnitOptions
                current: Config.services.weatherUnits
                onSelected: value => Config.services.weatherUnits = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Data units"
            description: "Binary uses KiB/MiB steps; Decimal uses KB/MB steps for storage and network speeds."

            SettingDropdown {
                implicitWidth: 200
                options: root.dataUnitOptions
                current: Config.services.dataUnits
                onSelected: value => Config.services.dataUnits = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Clock format"
            description: "12-hour or 24-hour clock. Auto follows the system locale."

            SettingDropdown {
                implicitWidth: 200
                options: root.clockFormatOptions
                current: Config.services.clockFormat
                onSelected: value => Config.services.clockFormat = value
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Legacy services.sensorUnits and services.gpuType are not wired in isleap and are intentionally not exposed here."
            color: Colors.on_surface_variant
            font.family: root.screenTokens.fonts.ui
            font.pixelSize: root.screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }
    }
}
