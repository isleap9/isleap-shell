import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Workspace capsule style, count and indicator controls for the active scope.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Workspaces"
    subtitle: "Workspace capsule style, count and per-workspace indicators."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaceStyle"
        label: "Workspace style"
        description: "Indicator style inside the workspace capsule."

        Segmented {
            options: [
                { value: "shapes", label: "Shapes" },
                { value: "dots", label: "Dots" },
                { value: "numbers", label: "Numbers" }
            ]
            value: cfg.bar.workspaceStyle
            onSelected: value => cfg.bar.workspaceStyle = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaceCount"
        label: "Workspace count"
        description: "Number of workspace slots shown on the bar."

        SettingsSlider {
            minimum: 3
            maximum: 10
            step: 1
            decimals: 0
            value: cfg.bar.workspaceCount
            sliderWidth: 200
            onMoved: value => cfg.bar.workspaceCount = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.activeIndicator"
        label: "Active indicator"
        description: "Moving highlight on the focused workspace."

        M3Switch {
            checked: cfg.bar.workspaces.activeIndicator
            onToggled: checked => cfg.bar.workspaces.activeIndicator = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.activeTrail"
        label: "Active trail"
        description: "Let a fading highlight trail behind the active indicator while it moves."

        M3Switch {
            checked: cfg.bar.workspaces.activeTrail
            onToggled: checked => cfg.bar.workspaces.activeTrail = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.occupiedBg"
        label: "Occupied background"
        description: "Draw a subtle rounded background behind workspaces that have windows."

        M3Switch {
            checked: cfg.bar.workspaces.occupiedBg
            onToggled: checked => cfg.bar.workspaces.occupiedBg = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.showUnoccupied"
        label: "Show unoccupied"
        description: "Show empty workspace slots instead of only active and occupied workspaces."

        M3Switch {
            checked: cfg.bar.workspaces.showUnoccupied
            onToggled: checked => cfg.bar.workspaces.showUnoccupied = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.perMonitor"
        label: "Per monitor"
        description: "Only count workspace windows and occupancy on the monitor that hosts this bar."

        M3Switch {
            checked: cfg.bar.workspaces.perMonitor
            onToggled: checked => cfg.bar.workspaces.perMonitor = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.showWindows"
        label: "Show windows"
        description: "Show app icons of open windows on each workspace."

        M3Switch {
            checked: cfg.bar.workspaces.showWindows
            onToggled: checked => cfg.bar.workspaces.showWindows = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.showWindowsOnSpecialWorkspaces"
        enabled: cfg.bar.workspaces.showWindows
        label: "Show windows on special workspaces"
        description: "Show open-window app icons on active special workspaces too, using the max window icons limit."

        M3Switch {
            checked: cfg.bar.workspaces.showWindowsOnSpecialWorkspaces
            onToggled: checked => cfg.bar.workspaces.showWindowsOnSpecialWorkspaces = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.workspaces.maxWindowIcons"
        enabled: cfg.bar.workspaces.showWindows
        label: "Max window icons"
        description: "Maximum app icons shown per workspace (0 hides them)."

        SettingsSlider {
            minimum: 0
            maximum: 5
            step: 1
            decimals: 0
            value: cfg.bar.workspaces.maxWindowIcons
            sliderWidth: 200
            onMoved: value => cfg.bar.workspaces.maxWindowIcons = Math.round(value)
        }
    }
}
