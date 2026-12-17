import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Display settings for the selected monitor: resolution, refresh rate, scale,
// orientation, VRR, mirroring, enabled, position, identify and DPMS.
Card {
    id: card
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    required property var controller

    title: "Display settings"
    subtitle: "Click a monitor in the layout above to edit it. Changes that can blank a screen revert after 12 seconds unless you keep them."

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Text {
            text: "Editing"
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
        }

        Segmented {
            options: card.controller.monitors.map(m => ({ value: m.name, label: m.name }))
            value: card.controller.selName
            onSelected: value => card.controller.selectedName = value
        }

        Item { Layout.fillWidth: true }

        PillButton {
            text: "Open monitors.lua"
            icon: "edit"
            onClicked: Quickshell.execDetached([
                "kitty", "-e", "micro",
                Quickshell.env("HOME") + "/.config/hypr/modules/monitors.lua"
            ])
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "aspect_ratio"
        label: "Resolution"
        description: "The monitor's native resolution is the sharpest"

        SettingDropdown {
            options: card.controller.resolutionOptions
            current: card.controller.selResolution
            onSelected: value => card.controller.setResolution(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "speed"
        label: "Refresh rate"
        description: "Preferred lets the monitor pick its best mode"

        SettingDropdown {
            options: card.controller.rateOptions
            current: card.controller.selRate
            onSelected: value => card.controller.setRate(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "photo_size_select_large"
        label: "Scale"
        description: card.controller.scaleWarning !== ""
            ? card.controller.scaleWarning
            : "1 = native. 1.25 and 1.5 keep text crisp"

        SettingStepper {
            value: card.controller.sel.scale ? card.controller.sel.scale : 1
            from: 0.5
            to: 4
            step: 0.25
            decimals: 2
            onChanged: value => card.controller.commit({ scale: value }, true)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "screen_rotation"
        label: "Orientation"
        description: card.controller.transformValue >= 4 ? "Flipped" : "Normal orientation"

        RowLayout {
            spacing: 10

            Segmented {
                segmentWidth: 66
                options: [
                    { value: "0", label: "Normal" },
                    { value: "1", label: "90°" },
                    { value: "2", label: "180°" },
                    { value: "3", label: "270°" }
                ]
                value: String(card.controller.transformValue % 4)
                onSelected: value => card.controller.commit({
                    transform: Number(value) + (card.controller.transformValue >= 4 ? 4 : 0)
                }, true)
            }

            M3Switch {
                checked: card.controller.transformValue >= 4
                onToggled: checked => card.controller.commit({
                    transform: (card.controller.transformValue % 4) + (checked ? 4 : 0)
                }, true)
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "sync"
        label: "Variable refresh rate (VRR)"
        description: "Applies instantly — it can't blank the screen"

        M3Switch {
            checked: Number(card.controller.sel.vrr) > 0
            onToggled: checked => card.controller.commit({ vrr: checked ? 1 : 0 }, false)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "content_copy"
        label: "Mirror of"
        description: "Shows the same picture as another monitor"

        SettingDropdown {
            options: card.controller.mirrorOptions
            current: card.controller.sel.mirror ? card.controller.sel.mirror : ""
            onSelected: value => card.controller.commit({ mirror: value }, true)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "power_settings_new"
        label: "Monitor enabled"
        description: card.controller.sel.disabled === true
            ? "Disabled — its windows and workspaces move to the other monitor"
            : "Disabling moves all its windows and workspaces to the other monitor."

        M3Switch {
            checked: card.controller.sel.disabled !== true
            onToggled: checked => card.controller.setEnabled(checked)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "open_with"
        label: "Position"
        description: card.controller.overlapWarning !== ""
            ? card.controller.overlapWarning
            : "Logical pixels from the top-left of the arrangement"

        ColumnLayout {
            spacing: 8

            RowLayout {
                spacing: 6
                PillButton {
                    text: "Right of others"
                    onClicked: card.controller.commit({ position: "auto-right" }, true)
                }
                PillButton {
                    text: "Left"
                    onClicked: card.controller.commit({ position: "auto-left" }, true)
                }
            }

            RowLayout {
                spacing: 6
                PillButton {
                    text: "Above"
                    onClicked: card.controller.commit({ position: "auto-up" }, true)
                }
                PillButton {
                    text: "Below"
                    onClicked: card.controller.commit({ position: "auto-down" }, true)
                }
            }

            SettingTextBox {
                implicitWidth: 240
                text: card.controller.sel.position && String(card.controller.sel.position).indexOf("auto") !== 0
                    ? String(card.controller.sel.position)
                    : ""
                placeholder: card.controller.selected
                    ? (card.controller.selected.x + "x" + card.controller.selected.y)
                    : "1920x0"
                onAccepted: value => card.controller.setPosition(value)
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "sensors"
        label: "Identify"
        description: "Shows the monitor's name on it for a few seconds"

        PillButton {
            text: "Identify"
            filled: true
            onClicked: card.controller.identify(card.controller.selName)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "lightbulb"
        label: "Screen"
        description: "Not saved — the screen turns back on after a reload"

        M3Switch {
            checked: card.controller.selected ? card.controller.selected.dpmsStatus === true : false
            onToggled: checked => Displays.setDpms(card.controller.selName, checked)
        }
    }
}
