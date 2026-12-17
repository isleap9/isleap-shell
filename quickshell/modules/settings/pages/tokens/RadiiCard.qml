import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Corner radius tokens with a live shape preview. The frame radius is not a
// token-file key: it follows appearance.frameRadius and lives in Bar settings.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    title: "Corner radii"
    subtitle: "Shape rounding tokens in pixels. Each monitor can override these values."

    readonly property var keys: ["iconHover", "small", "medium", "card", "cardLarge", "drawer", "flare"]
    readonly property var labels: ({
        iconHover: "Icon hover",
        small: "Small",
        medium: "Medium",
        card: "Card",
        cardLarge: "Large card",
        drawer: "Drawer",
        flare: "Flare"
    })

    function valueFor(key: string): real {
        const raw = Number(SettingsScope.tokenValue("radii." + key));
        return isFinite(raw) ? Math.max(0, raw) : 0;
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignHCenter
        spacing: 16

        StyledRect {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            radius: Math.min(root.valueFor("iconHover"), 24)
            color: Colors.primary_container

            MaterialIcon {
                anchors.centerIn: parent
                icon: "touch_app"
                size: 22
                color: Colors.on_primary_container
            }
        }

        StyledRect {
            Layout.preferredWidth: 112
            Layout.preferredHeight: 64
            radius: Math.min(root.valueFor("card"), 32)
            color: Colors.secondary_container

            Text {
                anchors.centerIn: parent
                text: "Card " + root.valueFor("card") + " px"
                color: Colors.on_secondary_container
                font.family: root.screenTokens.fonts.ui
                font.pixelSize: root.screenTokens.fonts.caption
                font.weight: root.screenTokens.fonts.weightMedium
            }
        }

        StyledRect {
            Layout.preferredWidth: 112
            Layout.preferredHeight: 64
            radius: Math.min(root.valueFor("drawer"), 32)
            color: Colors.tertiary_container

            Text {
                anchors.centerIn: parent
                text: "Drawer " + root.valueFor("drawer") + " px"
                color: Colors.on_tertiary_container
                font.family: root.screenTokens.fonts.ui
                font.pixelSize: root.screenTokens.fonts.caption
                font.weight: root.screenTokens.fonts.weightMedium
            }
        }

        StyledRect {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            radius: Math.min(root.valueFor("flare"), 24)
            color: Colors.surface_container_highest

            MaterialIcon {
                anchors.centerIn: parent
                icon: "rounded_corner"
                size: 22
                color: Colors.on_surface_variant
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
            description: "radii." + tokenRow.modelData
            scopeKind: "token"
            scopePath: "radii." + tokenRow.modelData

            SettingsSlider {
                minimum: 0
                maximum: 64
                step: 1
                decimals: 0
                suffix: " px"
                sliderWidth: 170
                value: SettingsScope.tokenValue("radii." + tokenRow.modelData)
                onMoved: value => SettingsScope.setToken("radii." + tokenRow.modelData, value)
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "Frame radius is not a token: it follows appearance.frameRadius (currently "
            + SettingsScope.config.appearance.frameRadius + " px) and is edited in Bar → Bar & frame."
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }
}
