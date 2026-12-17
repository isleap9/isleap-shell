import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Layout spacing tokens with a live bar preview of each step.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    title: "Spacing"
    subtitle: "Layout spacing steps in pixels. Each monitor can override these values."

    readonly property var keys: ["xs", "sm", "md", "lg", "xl", "xxl"]
    readonly property var labels: ({
        xs: "Extra small",
        sm: "Small",
        md: "Medium",
        lg: "Large",
        xl: "Extra large",
        xxl: "Double extra large"
    })

    function spacingFor(key: string): real {
        const raw = Number(SettingsScope.tokenValue("spacing." + key));
        return isFinite(raw) ? Math.max(0, raw) : 0;
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignHCenter
        spacing: 16

        Repeater {
            model: root.keys

            delegate: ColumnLayout {
                id: previewColumn

                required property string modelData

                spacing: 4

                StyledRect {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 8 + Math.min(root.spacingFor(previewColumn.modelData), 48)
                    radius: 10
                    color: Colors.primary_container
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: previewColumn.modelData
                    color: Colors.on_surface
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.caption
                    font.weight: root.screenTokens.fonts.weightMedium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.spacingFor(previewColumn.modelData) + " px"
                    color: Colors.on_surface_variant
                    font.family: root.screenTokens.fonts.mono
                    font.pixelSize: root.screenTokens.fonts.caption
                }
            }
        }
    }

    Repeater {
        model: root.keys

        delegate: SettingRow {
            id: tokenRow

            required property string modelData

            Layout.fillWidth: true
            label: root.labels[tokenRow.modelData] || tokenRow.modelData
            description: "spacing." + tokenRow.modelData
            scopeKind: "token"
            scopePath: "spacing." + tokenRow.modelData

            SettingsSlider {
                minimum: 0
                maximum: 64
                step: 1
                decimals: 0
                suffix: " px"
                sliderWidth: 170
                value: SettingsScope.tokenValue("spacing." + tokenRow.modelData)
                onMoved: value => SettingsScope.setToken("spacing." + tokenRow.modelData, value)
            }
        }
    }
}
