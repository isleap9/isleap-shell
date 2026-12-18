import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors

// Global-only launcher app library preferences: favourite and hidden app ids
// plus fuzzy matching switches. Rows bind global Config with scope paths so
// monitor scope locks them as global-only.
Card {
    id: root

    title: "App library"
    subtitle: "App library preferences are global and apply to the launcher on every monitor."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.favouriteApps"
        label: "Favourite apps"
        description: "Desktop entry ids pinned to the top of launcher app results."

        StringListEditor {
            Layout.preferredWidth: 340
            placeholder: "Add app id"
            addLabel: "Add"
            value: Config.launcher.favouriteApps
            onEdited: list => Config.launcher.favouriteApps = list
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.hiddenApps"
        label: "Hidden apps"
        description: "Desktop entry ids excluded from launcher app results."

        StringListEditor {
            Layout.preferredWidth: 340
            placeholder: "Add app id"
            addLabel: "Add"
            value: Config.launcher.hiddenApps
            onEdited: list => Config.launcher.hiddenApps = list
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.useFuzzy.apps"
        label: "Fuzzy app search"
        description: "Allow fuzzy matching when searching applications."

        M3Switch {
            checked: Config.launcher.useFuzzy.apps
            onToggled: checked => Config.launcher.useFuzzy.apps = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.useFuzzy.actions"
        label: "Fuzzy action search"
        description: "Allow fuzzy matching when searching shell actions."

        M3Switch {
            checked: Config.launcher.useFuzzy.actions
            onToggled: checked => Config.launcher.useFuzzy.actions = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.useFuzzy.schemes"
        label: "Fuzzy scheme search"
        description: "Allow fuzzy matching when searching colour schemes."

        M3Switch {
            checked: Config.launcher.useFuzzy.schemes
            onToggled: checked => Config.launcher.useFuzzy.schemes = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.useFuzzy.variants"
        label: "Fuzzy variant search"
        description: "Allow fuzzy matching when searching Material 3 scheme variants."

        M3Switch {
            checked: Config.launcher.useFuzzy.variants
            onToggled: checked => Config.launcher.useFuzzy.variants = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.useFuzzy.wallpapers"
        label: "Fuzzy wallpaper search"
        description: "Allow fuzzy matching in the launcher wallpaper grid."

        M3Switch {
            checked: Config.launcher.useFuzzy.wallpapers
            onToggled: checked => Config.launcher.useFuzzy.wallpapers = checked
        }
    }
}
