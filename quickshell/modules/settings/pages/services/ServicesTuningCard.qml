import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Global service tuning: visualiser bar count plus a note about legacy keys
// that are not wired in isleap and therefore not exposed as controls.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    title: "Service tuning"
    subtitle: "Visualiser sampling detail and notes about legacy service keys."

    SettingRow {
        Layout.fillWidth: true
        label: "Visualiser bars"
        description: "Number of bars drawn by the audio visualiser in the dashboard cover and background visualiser. Higher values give finer detail at a higher render cost."

        SettingStepper {
            from: 10
            to: 120
            step: 2
            decimals: 0
            suffix: ""
            value: Math.max(10, Math.min(120, Math.round(Number(Config.services.visualiserBars) || 60)))
            onChanged: value => {
                const bars = Math.round(Number(value));
                if (isFinite(bars) && bars >= 10 && bars <= 120)
                    Config.services.visualiserBars = bars;
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "Legacy keys services.smartScheme, services.sensorUnits and services.gpuType are not wired in isleap and are intentionally not exposed as controls. Weather location override (services.weatherLocation) lives on the Dashboard weather card; weather units, data units and clock format live on Language & Region."
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }
}
