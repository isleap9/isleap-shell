import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Typography settings: scoped UI/mono font families plus size and weight
// tokens, with a live specimen using the resolved values.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    title: "Typography"
    subtitle: "Font families follow the active scope; text sizes and weights are design tokens."

    readonly property var sizeKeys: ["body", "secondary", "caption", "sectionTitle", "pageTitle", "clock", "terminal"]
    readonly property var weightKeys: ["weightLight", "weightRegular", "weightMedium"]
    readonly property var labels: ({
        body: "Body",
        secondary: "Secondary text",
        caption: "Caption",
        sectionTitle: "Section title",
        pageTitle: "Page title",
        clock: "Clock",
        terminal: "Terminal",
        weightLight: "Light weight",
        weightRegular: "Regular weight",
        weightMedium: "Medium weight"
    })

    function tokenNumber(path: string, fallback: real): real {
        const raw = Number(SettingsScope.tokenValue(path));
        return isFinite(raw) ? raw : fallback;
    }

    StyledRect {
        Layout.fillWidth: true
        implicitHeight: specimen.implicitHeight + 28
        radius: 20
        color: Colors.surface_container_lowest

        ColumnLayout {
            id: specimen
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            anchors.topMargin: 14
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: "Typography specimen"
                color: Colors.on_surface
                font.family: String(SettingsScope.config.appearance.fontUi || "Rubik")
                font.pixelSize: Math.max(8, Math.min(32, root.tokenNumber("fonts.sectionTitle", 16)))
                font.weight: Math.round(root.tokenNumber("fonts.weightMedium", 500))
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: "The quick brown fox jumps over the lazy dog."
                color: Colors.on_surface_variant
                font.family: String(SettingsScope.config.appearance.fontUi || "Rubik")
                font.pixelSize: Math.max(8, Math.min(48, root.tokenNumber("fonts.body", 14)))
                font.weight: Math.round(root.tokenNumber("fonts.weightRegular", 400))
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "fn main() { println!(\"Hello, isleap\"); }"
                color: Colors.on_surface_variant
                font.family: String(SettingsScope.config.appearance.fontMono || "JetBrains Mono")
                font.pixelSize: Math.max(8, Math.min(32, root.tokenNumber("fonts.terminal", 14)))
                font.weight: Math.round(root.tokenNumber("fonts.weightLight", 300))
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: "Caption " + root.tokenNumber("fonts.caption", 12) + " px · Secondary "
                    + root.tokenNumber("fonts.secondary", 13) + " px · Page title "
                    + root.tokenNumber("fonts.pageTitle", 28) + " px · Clock "
                    + root.tokenNumber("fonts.clock", 168) + " px"
                color: Colors.outline
                font.family: String(SettingsScope.config.appearance.fontUi || "Rubik")
                font.pixelSize: Math.max(8, Math.min(16, root.tokenNumber("fonts.caption", 12)))
                font.weight: Math.round(root.tokenNumber("fonts.weightLight", 300))
                wrapMode: Text.WordWrap
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "UI font"
        description: "Interface font family for the shell."
        scopeKind: "config"
        scopePath: "appearance.fontUi"

        SettingTextField {
            implicitWidth: 220
            maximumLength: 120
            placeholderText: "Rubik"
            text: String(SettingsScope.config.appearance.fontUi || "Rubik")
            onEdited: value => {
                const name = String(value).trim();
                if (name.length > 0)
                    SettingsScope.config.appearance.fontUi = name;
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Mono font"
        description: "Terminal and code font family."
        scopeKind: "config"
        scopePath: "appearance.fontMono"

        SettingTextField {
            implicitWidth: 220
            maximumLength: 120
            placeholderText: "JetBrains Mono"
            text: String(SettingsScope.config.appearance.fontMono || "JetBrains Mono")
            onEdited: value => {
                const name = String(value).trim();
                if (name.length > 0)
                    SettingsScope.config.appearance.fontMono = name;
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "Font sizes (px)"
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        font.weight: root.screenTokens.fonts.weightMedium
    }

    Repeater {
        model: root.sizeKeys

        delegate: SettingRow {
            id: sizeRow

            required property string modelData

            Layout.fillWidth: true
            label: root.labels[sizeRow.modelData] || sizeRow.modelData
            description: "fonts." + sizeRow.modelData
            scopeKind: "token"
            scopePath: "fonts." + sizeRow.modelData

            SettingsSlider {
                minimum: 8
                maximum: 200
                step: 1
                decimals: 0
                suffix: " px"
                sliderWidth: 170
                value: SettingsScope.tokenValue("fonts." + sizeRow.modelData)
                onMoved: value => SettingsScope.setToken("fonts." + sizeRow.modelData, value)
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "Font weights"
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        font.weight: root.screenTokens.fonts.weightMedium
    }

    Repeater {
        model: root.weightKeys

        delegate: SettingRow {
            id: weightRow

            required property string modelData

            Layout.fillWidth: true
            label: root.labels[weightRow.modelData] || weightRow.modelData
            description: "fonts." + weightRow.modelData
            scopeKind: "token"
            scopePath: "fonts." + weightRow.modelData

            SettingsSlider {
                minimum: 100
                maximum: 900
                step: 100
                decimals: 0
                sliderWidth: 170
                value: SettingsScope.tokenValue("fonts." + weightRow.modelData)
                onMoved: value => SettingsScope.setToken("fonts." + weightRow.modelData, value)
            }
        }
    }
}
