import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Bar edge picker plus bar and frame sizes for the active scope. Edge choices
// and size sliders read/write SettingsScope.config so monitor scope edits
// only that screen's sparse overlay.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config

    spacing: 16

    Card {
        Layout.fillWidth: true
        title: "Bar edge"
        subtitle: "Choose which screen edge hosts the bar. The bar and reserved window space move instantly."

        BarEdgePreview {
            Layout.alignment: Qt.AlignHCenter
            edge: cfg.bar.edge
            onEdgePicked: edge => cfg.bar.edge = edge
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8

            Segmented {
                options: [
                    { value: "left", label: "Left" },
                    { value: "top", label: "Top" },
                    { value: "right", label: "Right" },
                    { value: "bottom", label: "Bottom" }
                ]
                value: cfg.bar.edge
                onSelected: value => cfg.bar.edge = value
            }

            ScopeOverrideBadge {
                Layout.alignment: Qt.AlignVCenter
                scopePath: "bar.edge"
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Bar & frame"
        subtitle: "Sizes apply live to the frame cutout and its exclusive zones."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "bar.thickness"
            label: "Bar thickness"
            description: "Width of the bar strip on its edge."

            SettingsSlider {
                minimum: 44
                maximum: 96
                step: 2
                decimals: 0
                suffix: " px"
                value: cfg.bar.thickness
                sliderWidth: 200
                onMoved: value => cfg.bar.thickness = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "appearance.frameThickness"
            label: "Frame thickness"
            description: "Border around the desktop on the other three edges."

            SettingsSlider {
                minimum: 4
                maximum: 24
                step: 1
                decimals: 0
                suffix: " px"
                value: cfg.appearance.frameThickness
                sliderWidth: 200
                onMoved: value => cfg.appearance.frameThickness = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "appearance.frameRadius"
            label: "Frame radius"
            description: "Corner radius of the desktop cutout inside the frame."

            SettingsSlider {
                minimum: 12
                maximum: 64
                step: 1
                decimals: 0
                suffix: " px"
                value: cfg.appearance.frameRadius
                sliderWidth: 200
                onMoved: value => cfg.appearance.frameRadius = Math.round(value)
            }
        }
    }
}
