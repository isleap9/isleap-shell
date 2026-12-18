import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Animation settings: global scale multiplier and curve presets.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    readonly property var curvePresets: [
        { value: "material", label: "Caelestia", detail: "Caelestia Shell 2.6 motion tokens (default)" },
        { value: "smooth", label: "Smooth", detail: "Gentle ease in and out applied to every token" },
        { value: "snappy", label: "Snappy", detail: "Fast start, quick settle" },
        { value: "linear", label: "Linear", detail: "Constant speed" }
    ]

    function resetPage(): void {
        Config.batchUpdate(() => {
            Config.appearance.animScale = Defaults.appearance.animScale;
            Config.appearance.curvePreset = Defaults.appearance.curvePreset;
        });
    }

    Card {
        Layout.fillWidth: true
        title: "Motion scale"
        subtitle: "Multiplier for every animation duration in the shell. Set to 0 to disable animations."

        SettingRow {
            Layout.fillWidth: true
            label: "Animation scale"
            description: "Scales all Caelestia duration tokens: standard, expressive spatial and effects."

            SettingsSlider {
                minimum: 0
                maximum: 2
                step: 0.05
                decimals: 2
                suffix: "×"
                value: Config.appearance.animScale
                sliderWidth: 200
                onMoved: value => Config.appearance.animScale = value
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Curve preset"
        subtitle: "Caelestia defaults matched to Shell 2.6; presets override the curves centrally."

        Flow {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: root.curvePresets

                delegate: Chip {
                    required property var modelData
                    label: modelData.label
                    selected: Config.appearance.curvePreset === modelData.value
                    onClicked: Config.appearance.curvePreset = modelData.value
                }
            }
        }

        Text {
            Layout.fillWidth: true
            readonly property var selected: {
                for (const preset of root.curvePresets) {
                    if (preset.value === Config.appearance.curvePreset)
                        return preset;
                }
                return root.curvePresets[0];
            }
            text: selected.detail
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Raw motion tokens"
        subtitle: "Fine-grained duration and cubic-bezier curve tokens are edited on Tokens → Motion."

        Text {
            Layout.fillWidth: true
            text: "Raw animation duration and curve overrides on Tokens → Motion are global-only, not per-monitor: they stay locked in monitor scope. The Motion scale and curve preset on this page still apply on top of and transform those raw tokens at runtime."
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Motion preview"
        subtitle: "Watch the default spatial and emphasized curves with the current scale."

        CurvePreview {
            Layout.fillWidth: true
        }
    }
}
