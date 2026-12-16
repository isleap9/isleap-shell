import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Advanced monitor color / bit depth / ICC settings.
Card {
    id: card

    required property var controller

    title: "Advanced"
    subtitle: "Color and bit depth for " + (card.controller.selName !== "" ? card.controller.selName : "the selected monitor") + ". Only change these if you know what they do."

    SettingRow {
        Layout.fillWidth: true
        icon: "tune"
        label: "Show advanced settings"
        description: "Bit depth, color management, HDR brightness and ICC profile"

        M3Switch {
            checked: card.controller.advanced
            onToggled: checked => card.controller.advanced = checked
        }
    }

    SettingRow {
        visible: card.controller.advanced
        Layout.fillWidth: true
        icon: "gradient"
        label: "Bit depth"
        description: Number(card.controller.sel.bitdepth) === 10
            ? "Many apps and captures have issues with 10-bit"
            : "8-bit is the safe default"

        Segmented {
            options: [
                { value: "8", label: "8-bit" },
                { value: "10", label: "10-bit" }
            ]
            value: Number(card.controller.sel.bitdepth) === 10 ? "10" : "8"
            onSelected: value => card.controller.commit({ bitdepth: Number(value) }, false)
        }
    }

    SettingRow {
        visible: card.controller.advanced
        Layout.fillWidth: true
        icon: "palette"
        label: "Color management"
        description: card.controller.hdrOn ? "HDR is experimental on Hyprland" : "sRGB is the safe default"

        SettingDropdown {
            options: card.controller.cmOptions
            current: card.controller.sel.cm ? card.controller.sel.cm : "srgb"
            onSelected: value => card.controller.commit({ cm: value }, false)
        }
    }

    SettingRow {
        visible: card.controller.advanced && card.controller.hdrOn
        Layout.fillWidth: true
        icon: "brightness_6"
        label: "SDR brightness"
        description: "How bright SDR content looks in HDR mode"

        SettingStepper {
            value: card.controller.sel.sdrbrightness ? card.controller.sel.sdrbrightness : 1
            from: 0.5
            to: 2
            step: 0.05
            decimals: 2
            onChanged: value => card.controller.commit({ sdrbrightness: value }, false)
        }
    }

    SettingRow {
        visible: card.controller.advanced && card.controller.hdrOn
        Layout.fillWidth: true
        icon: "water_drop"
        label: "SDR saturation"
        description: "Color intensity of SDR content in HDR mode"

        SettingStepper {
            value: card.controller.sel.sdrsaturation ? card.controller.sel.sdrsaturation : 1
            from: 0
            to: 2
            step: 0.05
            decimals: 2
            onChanged: value => card.controller.commit({ sdrsaturation: value }, false)
        }
    }

    SettingRow {
        visible: card.controller.advanced
        Layout.fillWidth: true
        icon: "description"
        label: "ICC profile"
        description: "Absolute path to a .icc / .icm file. Empty = none"

        SettingTextBox {
            implicitWidth: 260
            text: card.controller.sel.icc ? card.controller.sel.icc : ""
            placeholder: "/usr/share/color/icc/profile.icc"
            onAccepted: value => card.controller.setIcc(value)
        }
    }
}
