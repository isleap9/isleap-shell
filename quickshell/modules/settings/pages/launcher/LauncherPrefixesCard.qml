import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Global-only launcher prefix mode characters. Rows bind global Config with
// scope paths so monitor scope locks them as global-only.
Card {
    id: root

    title: "Prefix modes"
    subtitle: "Single-character prefixes switch the launcher into a mode. Clear a field to disable that mode. Prefixes are global."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.prefixes.actions"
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
        scopePath: "launcher.prefixes.calc"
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
        scopePath: "launcher.prefixes.emoji"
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
