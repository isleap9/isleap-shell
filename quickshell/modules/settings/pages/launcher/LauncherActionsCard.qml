import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors
import "../../SettingsDefaults.js" as Defaults

// Global-only custom launcher shell actions. The row carries a scope path so
// monitor scope locks it, and the editor binds global Config directly.
Card {
    id: root

    title: "Launcher actions"
    subtitle: "Custom actions shown in launcher action results. Actions are global and shared across all monitors. Empty list uses built-in default actions. Autocomplete and Set mode map to command tokens, and command is the source of truth."

    function resetActions(): void {
        if (SettingsScope.isScreen)
            return;
        Config.launcher.actions = JSON.parse(JSON.stringify(Defaults.launcher.actions));
    }

    SettingRow {
        id: actionsRow
        Layout.fillWidth: true
        scopePath: "launcher.actions"
        label: "Custom actions"
        description: "Define your own launcher actions with command arguments. Autocomplete and Set mode selections write the equivalent command tokens ([\"autocomplete\", …] or [\"setMode\", …]); command is the source of truth. Empty list uses built-in default actions."
    }

    LauncherActionsEditor {
        Layout.fillWidth: true
        interactive: !actionsRow.scopeBlocked
        value: Config.launcher.actions
        onEdited: list => Config.launcher.actions = list
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Reset to defaults"
            icon: "restart_alt"
            interactive: !actionsRow.scopeBlocked
            onClicked: root.resetActions()
        }
    }
}
