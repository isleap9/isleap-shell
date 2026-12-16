import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Launcher settings: result count, filter chips and prefix modes.
ColumnLayout {
    id: root

    spacing: 16

    function resetPage(): void {
        Config.launcher.maxResults = Defaults.launcher.maxResults;
        Config.launcher.showChips = Defaults.launcher.showChips;
        Config.launcher.prefixes.actions = Defaults.launcher.prefixes.actions;
        Config.launcher.prefixes.calc = Defaults.launcher.prefixes.calc;
        Config.launcher.prefixes.emoji = Defaults.launcher.prefixes.emoji;
    }

    Card {
        Layout.fillWidth: true
        title: "Results"
        subtitle: "How many matches the launcher shows at once."

        SettingRow {
            Layout.fillWidth: true
            label: "Maximum results"
            description: "Number of result rows shown above the search field."

            SettingsSlider {
                minimum: 1
                maximum: 8
                step: 1
                decimals: 0
                value: Config.launcher.maxResults
                sliderWidth: 200
                onMoved: value => Config.launcher.maxResults = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Filter chips"
            description: "Show the All, Apps, Actions, Clipboard and Wallpapers chips."

            M3Switch {
                checked: Config.launcher.showChips
                onToggled: checked => Config.launcher.showChips = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Prefix modes"
        subtitle: "Single-character prefixes switch the launcher into a mode. Clear a field to disable that mode."

        SettingRow {
            Layout.fillWidth: true
            label: "Actions prefix"
            description: "Show shell actions when the query starts with this character."

            SettingTextField {
                implicitWidth: 72
                maximumLength: 1
                placeholderText: ">"
                text: Config.launcher.prefixes.actions
                onEdited: value => Config.launcher.prefixes.actions = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Calculator prefix"
            description: "Evaluate math expressions with this prefix."

            SettingTextField {
                implicitWidth: 72
                maximumLength: 1
                placeholderText: "="
                text: Config.launcher.prefixes.calc
                onEdited: value => Config.launcher.prefixes.calc = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Emoji prefix"
            description: "Search the built-in emoji list with this prefix."

            SettingTextField {
                implicitWidth: 72
                maximumLength: 1
                placeholderText: ":"
                text: Config.launcher.prefixes.emoji
                onEdited: value => Config.launcher.prefixes.emoji = value
            }
        }
    }
}
