import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// On-screen display settings: visibility, hide delay and which indicators
// appear when volume, brightness or the microphone changes.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.osd.enabled = Defaults.osd.enabled;
            Config.osd.hideDelay = Defaults.osd.hideDelay;
            Config.osd.enableBrightness = Defaults.osd.enableBrightness;
            Config.osd.enableMicrophone = Defaults.osd.enableMicrophone;
            Config.osd.showOnHover = Defaults.osd.showOnHover;
        });
    }

    Card {
        Layout.fillWidth: true
        title: "On-screen display"
        subtitle: "The OSD grows out of the frame edge opposite the bar when a level changes."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "osd.enabled"
            label: "Enable OSD"
            description: "Show the on-screen display for volume and brightness changes."

            M3Switch {
                checked: cfg.osd.enabled
                onToggled: checked => cfg.osd.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "osd.hideDelay"
            label: "Hide delay"
            description: "Milliseconds the OSD stays visible after the last change."

            SettingsSlider {
                minimum: 100
                maximum: 10000
                step: 100
                decimals: 0
                suffix: " ms"
                value: cfg.osd.hideDelay
                sliderWidth: 200
                onMoved: value => cfg.osd.hideDelay = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "osd.enableBrightness"
            label: "Brightness indicator"
            description: "Show the OSD when the screen brightness changes."

            M3Switch {
                checked: cfg.osd.enableBrightness
                onToggled: checked => cfg.osd.enableBrightness = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "osd.enableMicrophone"
            label: "Microphone indicator"
            description: "Show the OSD when the microphone mute state changes."

            M3Switch {
                checked: cfg.osd.enableMicrophone
                onToggled: checked => cfg.osd.enableMicrophone = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "osd.showOnHover"
            label: "Show on hover"
            description: "Reveal the OSD edge area when hovering over it."

            M3Switch {
                checked: cfg.osd.showOnHover
                onToggled: checked => cfg.osd.showOnHover = checked
            }
        }
    }
}
