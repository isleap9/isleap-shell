import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors

// Global-only game mode option overrides. Rows bind global Config directly and
// carry utilities.gameMode.* scope paths so monitor scope locks them.
Card {
    id: root

    title: "Game mode"
    subtitle: "Hyprland option overrides applied by GameMode while game mode is enabled and restored when it turns off. Game mode settings are global."

    SettingRow {
        id: optionsRow
        Layout.fillWidth: true
        scopePath: "utilities.gameMode.options"
        label: "Hyprland option overrides"
        description: "Map of Hyprland option names to values applied while game mode is enabled, for example animations:enabled = 0 or general:gaps_out = 0. Values parse as numbers or booleans when possible and stay text otherwise."
    }

    GameModeOptionsEditor {
        Layout.fillWidth: true
        interactive: !optionsRow.scopeBlocked
        value: Config.utilities.gameMode.options
        onEdited: map => Config.utilities.gameMode.options = map
    }
}
