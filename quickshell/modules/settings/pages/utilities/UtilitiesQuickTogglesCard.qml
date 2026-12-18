import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors

// Per-monitor quick toggle list editing utilities.quickToggles in the active scope.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Quick toggles"
    subtitle: "Choose which quick toggles appear in the utilities panel on this monitor and in what order."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.quickToggles"
        label: "Order and visibility"
        description: "Use the arrows to reorder toggles and the switches to show or hide them. Missing known toggles are added disabled; unknown entries are kept at the end."
    }

    QuickTogglesEditor {
        Layout.fillWidth: true
        value: cfg.utilities.quickToggles
        onEdited: list => cfg.utilities.quickToggles = list
    }
}
