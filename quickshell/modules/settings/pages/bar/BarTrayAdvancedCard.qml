import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors

// Global-only tray icon substitutions and hidden tray item ids. Rows bind
// global Config directly and carry bar.tray.* scope paths so monitor scope
// locks them as global-only.
Card {
    id: root

    title: "Tray customization"
    subtitle: "Tray icon substitutions and hidden tray icons are global and apply on every monitor."

    SettingRow {
        id: iconSubsRow
        Layout.fillWidth: true
        scopePath: "bar.tray.iconSubs"
        label: "Tray icon substitutions"
        description: "Replace tray item icons by matching the tray item id. Each row has an id, an icon and an image; image takes priority over icon when both are set. Icon names use the icon theme, raw paths and URLs are used as-is. First matching entry wins."
    }

    TrayIconSubsEditor {
        Layout.fillWidth: true
        interactive: !iconSubsRow.scopeBlocked
        value: Config.bar.tray.iconSubs
        onEdited: list => Config.bar.tray.iconSubs = list
    }

    SettingRow {
        id: hiddenIconsRow
        Layout.fillWidth: true
        scopePath: "bar.tray.hiddenIcons"
        label: "Hidden tray icons"
        description: "Tray item ids excluded from the bar tray and tray popout on every monitor."
    }

    StringListEditor {
        Layout.fillWidth: true
        interactive: !hiddenIconsRow.scopeBlocked
        placeholder: "Add tray item id"
        addLabel: "Add"
        value: Config.bar.tray.hiddenIcons
        onEdited: list => Config.bar.tray.hiddenIcons = list
    }
}
