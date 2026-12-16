import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Animation settings: global scale multiplier and curve presets.
ColumnLayout {
    id: root

    spacing: 16

    readonly property var curvePresets: [
        { value: "material", label: "Material", detail: "Standard Material 3 curves" },
        { value: "smooth", label: "Smooth", detail: "Gentle ease in and out" },
        { value: "snappy", label: "Snappy", detail: "Fast start, quick settle" },
        { value: "linear", label: "Linear", detail: "Constant speed" }
    ]

    function resetPage(): void {
        Config.appearance.animScale = Defaults.appearance.animScale;
        Config.appearance.curvePreset = Defaults.appearance.curvePreset;
    }

    Card {
        Layout.fillWidth: true
        title: "Motion scale"
        subtitle: "Multiplier for every animation duration in the shell. Set to 0 to disable animations."

        SettingRow {
            Layout.fillWidth: true
            label: "Animation scale"
            description: "Scales standard, emphasized, hover and switch durations together."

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
        subtitle: "Easing curves used for motion throughout the shell."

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
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            wrapMode: Text.WordWrap
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Motion preview"
        subtitle: "Watch the standard and emphasized curves with the current scale."

        CurvePreview {
            Layout.fillWidth: true
        }
    }
}
