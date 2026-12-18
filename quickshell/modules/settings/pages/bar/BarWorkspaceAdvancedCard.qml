import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors

// Advanced workspace settings: display types, labels and capitalisation edit
// the active scope via `cfg`; ignored window tags and icon rules are global-
// only rows bound directly to global Config with scope paths so monitor scope
// locks them.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    // Runtime ruling: WorkspaceFormat.resolveDisplayType only resolves
    // shapes/text/icons from displayType (dots and numbered styles come from
    // the legacy bar.workspaceStyle setting above), so the settings design's
    // dots/numbers displayType options are intentionally not exposed here.
    readonly property var displayTypeOptions: [
        { value: "shapes", label: "Shapes" },
        { value: "icons", label: "Icons" },
        { value: "text", label: "Text" }
    ]

    readonly property var capitalisationOptions: [
        { value: "preserve", label: "Preserve" },
        { value: "upper", label: "Uppercase" },
        { value: "lower", label: "Lowercase" }
    ]

    title: "Advanced workspaces"
    subtitle: "Workspace display types, custom labels and capitalisation on this monitor. Ignored window tags and icon rules are global and apply on every monitor."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.displayType"
        label: "Workspace display type"
        description: "How workspaces are drawn: shapes, icons or text. Choosing shapes defers to the Workspace style above (shapes, dots or numbers); icons and text override it."

        SettingDropdown {
            implicitWidth: 220
            options: root.displayTypeOptions
            current: cfg.bar.workspaces.displayType
            onSelected: value => cfg.bar.workspaces.displayType = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.specialDisplayType"
        label: "Special workspace display type"
        description: "How active special workspaces are drawn: shapes, icons or text."

        SettingDropdown {
            implicitWidth: 220
            options: root.displayTypeOptions
            current: cfg.bar.workspaces.specialDisplayType
            onSelected: value => cfg.bar.workspaces.specialDisplayType = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.label"
        label: "Workspace label"
        description: "Custom label shown instead of workspace names or numbers. Active and occupied labels take priority."

        SettingTextField {
            implicitWidth: 220
            maximumLength: 64
            placeholderText: "Default workspace name"
            text: cfg.bar.workspaces.label
            onEdited: value => cfg.bar.workspaces.label = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.occupiedLabel"
        label: "Occupied workspace label"
        description: "Label for occupied workspaces, also used for the focused workspace unless an active label is set."

        SettingTextField {
            implicitWidth: 220
            maximumLength: 64
            placeholderText: "Occupied"
            text: cfg.bar.workspaces.occupiedLabel
            onEdited: value => cfg.bar.workspaces.occupiedLabel = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.activeLabel"
        label: "Active workspace label"
        description: "Label for the focused workspace; takes priority over occupied and custom labels."

        SettingTextField {
            implicitWidth: 220
            maximumLength: 64
            placeholderText: "Active"
            text: cfg.bar.workspaces.activeLabel
            onEdited: value => cfg.bar.workspaces.activeLabel = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.capitalisation"
        label: "Capitalisation"
        description: "Letter case for workspace names derived from the workspace: preserve, uppercase or lowercase. Custom labels are shown exactly as entered."

        SettingDropdown {
            implicitWidth: 220
            options: root.capitalisationOptions
            current: cfg.bar.workspaces.capitalisation
            onSelected: value => cfg.bar.workspaces.capitalisation = value
        }
    }

    SettingRow {
        id: ignoredTagsRow
        Layout.fillWidth: true
        scopePath: "bar.workspaces.ignoredTags"
        label: "Ignored window tags"
        description: "Window tags hidden from workspace occupancy counts and window icons across every monitor. Matching strips a trailing * from window tags; unmapped or class-less windows are always skipped."
    }

    StringListEditor {
        Layout.fillWidth: true
        interactive: !ignoredTagsRow.scopeBlocked
        placeholder: "Add window tag"
        addLabel: "Add"
        value: Config.bar.workspaces.ignoredTags
        onEdited: list => Config.bar.workspaces.ignoredTags = list
    }

    SettingRow {
        id: workspaceIconsRow
        Layout.fillWidth: true
        scopePath: "bar.workspaces.workspaceIcons"
        label: "Workspace icon rules"
        description: "Global icon rules for the icon display type, matched against workspace names. Each rule requires an icon; regex with optional flags is used when set, otherwise name must match exactly. First match wins."
    }

    IconRuleListEditor {
        Layout.fillWidth: true
        interactive: !workspaceIconsRow.scopeBlocked
        value: Config.bar.workspaces.workspaceIcons
        onEdited: list => Config.bar.workspaces.workspaceIcons = list
    }

    SettingRow {
        id: specialWorkspaceIconsRow
        Layout.fillWidth: true
        scopePath: "bar.workspaces.specialWorkspaceIcons"
        label: "Special workspace icon rules"
        description: "Global icon rules for the icon display type, matched against special workspace names. Each rule requires an icon; regex with optional flags is used when set, otherwise name must match exactly. First match wins."
    }

    IconRuleListEditor {
        Layout.fillWidth: true
        interactive: !specialWorkspaceIconsRow.scopeBlocked
        value: Config.bar.workspaces.specialWorkspaceIcons
        onEdited: list => Config.bar.workspaces.specialWorkspaceIcons = list
    }

    SettingRow {
        id: windowIconsRow
        Layout.fillWidth: true
        scopePath: "bar.workspaces.windowIcons"
        label: "Window icon rules"
        description: "Global custom app icon rules matched against window app ids before category and built-in icons. Each rule requires an icon; regex with optional flags is used when set, otherwise name must match exactly. First match wins."
    }

    IconRuleListEditor {
        Layout.fillWidth: true
        interactive: !windowIconsRow.scopeBlocked
        value: Config.bar.workspaces.windowIcons
        onEdited: list => Config.bar.workspaces.windowIcons = list
    }
}
