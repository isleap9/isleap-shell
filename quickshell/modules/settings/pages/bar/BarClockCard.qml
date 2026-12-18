import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Clock format, date, seconds, icon and background for the active scope.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Clock"
    subtitle: "Clock format, date, seconds, icon and background."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.clockFormat"
        label: "Clock format"
        description: "24-hour, 12-hour, or time with the date beside it. Clicking the clock toggles the dashboard."

        Segmented {
            segmentWidth: 96
            options: [
                { value: "24h", label: "24h" },
                { value: "12h", label: "12h" },
                { value: "with date", label: "With date" }
            ]
            value: cfg.bar.clockFormat
            onSelected: value => cfg.bar.clockFormat = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.showDate"
        label: "Show date"
        description: "Show a short date next to the clock in any format."

        M3Switch {
            checked: cfg.bar.showDate
            onToggled: checked => cfg.bar.showDate = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.clock.showSeconds"
        label: "Show seconds"
        description: "Add a seconds readout and update the clock every second."

        M3Switch {
            checked: cfg.bar.clock.showSeconds
            onToggled: checked => cfg.bar.clock.showSeconds = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.clock.showIcon"
        label: "Show icon"
        description: "Show a calendar icon above or beside the time."

        M3Switch {
            checked: cfg.bar.clock.showIcon
            onToggled: checked => cfg.bar.clock.showIcon = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.clock.background"
        label: "Background"
        description: "Draw a rounded pill background behind the clock."

        M3Switch {
            checked: cfg.bar.clock.background
            onToggled: checked => cfg.bar.clock.background = checked
        }
    }
}
