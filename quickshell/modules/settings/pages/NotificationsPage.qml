import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Notification settings: toast corner, auto-dismiss timeout and DND.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    readonly property var positions: [
        { value: "top-right", label: "Top right" },
        { value: "top-left", label: "Top left" },
        { value: "bottom-right", label: "Bottom right" },
        { value: "bottom-left", label: "Bottom left" }
    ]

    function resetPage(): void {
        Config.notifications.position = Defaults.notifications.position;
        Config.notifications.timeoutMs = Defaults.notifications.timeoutMs;
        Config.notifications.doNotDisturb = Defaults.notifications.doNotDisturb;
    }

    Card {
        Layout.fillWidth: true
        title: "Notification toasts"
        subtitle: "Toasts grow out of the chosen frame corner with flares."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Toast position"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }

            Text {
                Layout.fillWidth: true
                text: "Corner of the frame where new notification toasts appear and stack."
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 8

                Repeater {
                    model: root.positions

                    delegate: Chip {
                        required property var modelData
                        label: modelData.label
                        selected: Config.notifications.position === modelData.value
                        onClicked: Config.notifications.position = modelData.value
                    }
                }
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Auto-dismiss timeout"
            description: "Time before a toast hides itself. Apps can override this value."

            SettingsSlider {
                minimum: 1
                maximum: 15
                step: 1
                decimals: 0
                suffix: " s"
                value: Config.notifications.timeoutMs / 1000
                sliderWidth: 200
                onMoved: value => Config.notifications.timeoutMs = Math.round(value * 1000)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Do not disturb"
            description: "Suppress toast popups. Notifications are still stored in the control center."

            M3Switch {
                checked: Config.notifications.doNotDisturb
                onToggled: checked => Config.notifications.doNotDisturb = checked
            }
        }
    }
}
