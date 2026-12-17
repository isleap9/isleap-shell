import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../../SettingsEditors.js" as Editors

// Raw motion duration and curve tokens. All anim.* paths are global-only, so
// SettingRow locks these rows in monitor scope and shows the overrides badge
// whenever global tokens.json carries an override.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    title: "Motion tokens"
    subtitle: "Raw duration and curve overrides are global-only: monitor scope shows them locked. Animations → Motion scale and Curve preset still apply transforms at runtime."

    readonly property var durationKeys: [
        "small", "normal", "large", "extraLarge", "fastSpatial", "defaultSpatial",
        "slowSpatial", "fastEffects", "defaultEffects", "slowEffects"
    ]
    readonly property var curveKeys: [
        "emphasized", "emphasizedAccel", "emphasizedDecel", "standard", "standardAccel",
        "standardDecel", "fastSpatial", "defaultSpatial", "slowSpatial", "fastEffects",
        "defaultEffects", "slowEffects"
    ]
    readonly property var durationLabels: ({
        small: "Small",
        normal: "Normal",
        large: "Large",
        extraLarge: "Extra large",
        fastSpatial: "Fast spatial",
        defaultSpatial: "Default spatial",
        slowSpatial: "Slow spatial",
        fastEffects: "Fast effects",
        defaultEffects: "Default effects",
        slowEffects: "Slow effects"
    })
    readonly property var curveLabels: ({
        emphasized: "Emphasized",
        emphasizedAccel: "Emphasized accelerate",
        emphasizedDecel: "Emphasized decelerate",
        standard: "Standard",
        standardAccel: "Standard accelerate",
        standardDecel: "Standard decelerate",
        fastSpatial: "Fast spatial",
        defaultSpatial: "Default spatial",
        slowSpatial: "Slow spatial",
        fastEffects: "Fast effects",
        defaultEffects: "Default effects",
        slowEffects: "Slow effects"
    })

    Text {
        Layout.fillWidth: true
        text: "Runtime: Motion scale ×" + Appearance.anim.scale + ", curve preset "
            + Appearance.anim.curvePreset + " → default spatial " + Appearance.anim.defaultSpatial
            + " ms, emphasized " + Appearance.anim.emphasized + " ms. Edits below are only written in Global scope."
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }

    Text {
        Layout.fillWidth: true
        text: "Durations (ms)"
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        font.weight: root.screenTokens.fonts.weightMedium
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 10

        Repeater {
            model: root.durationKeys

            delegate: SettingRow {
                id: durationRow

                required property string modelData

                Layout.fillWidth: true
                label: root.durationLabels[durationRow.modelData] || durationRow.modelData
                description: "anim." + durationRow.modelData
                scopeKind: "token"
                scopePath: "anim." + durationRow.modelData

                SettingsSlider {
                    minimum: 0
                    maximum: 2000
                    step: 10
                    decimals: 0
                    suffix: " ms"
                    sliderWidth: 170
                    value: SettingsScope.tokenValue("anim." + durationRow.modelData)
                    onMoved: value => SettingsScope.setToken("anim." + durationRow.modelData, value)
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "Cubic-bezier curves (6 or 12 comma-separated numbers; invalid text is not saved)"
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        font.weight: root.screenTokens.fonts.weightMedium
        wrapMode: Text.WordWrap
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 10

        Repeater {
            model: root.curveKeys

            delegate: ColumnLayout {
                id: curveRow

                required property string modelData

                readonly property string curveText: Editors.formatCurveText(SettingsScope.tokenValue("anim.curves." + curveRow.modelData))
                property string draftText: ""
                property bool hasDraft: false
                property bool invalid: false

                Layout.fillWidth: true
                spacing: 4

                onCurveTextChanged: {
                    curveRow.hasDraft = false;
                    curveRow.invalid = false;
                    curveRow.draftText = "";
                }

                SettingRow {
                    Layout.fillWidth: true
                    label: root.curveLabels[curveRow.modelData] || curveRow.modelData
                    description: "anim.curves." + curveRow.modelData
                    scopeKind: "token"
                    scopePath: "anim.curves." + curveRow.modelData

                    SettingTextField {
                        implicitWidth: 260
                        maximumLength: 256
                        placeholderText: "0.2, 0, 0, 1, 1, 1"
                        text: curveRow.hasDraft ? curveRow.draftText : curveRow.curveText
                        onEdited: value => {
                            curveRow.draftText = value;
                            curveRow.hasDraft = true;
                            const parsed = Editors.parseCurveText(value);
                            curveRow.invalid = !parsed.valid;
                            if (parsed.valid) {
                                SettingsScope.setToken("anim.curves." + curveRow.modelData, parsed.values);
                                curveRow.hasDraft = false;
                                curveRow.invalid = false;
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: curveRow.invalid
                    text: "Invalid curve — enter 6 or 12 comma-separated numbers. Nothing was saved."
                    color: Colors.error
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.caption
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    CurvePreview {
        Layout.fillWidth: true
    }
}
