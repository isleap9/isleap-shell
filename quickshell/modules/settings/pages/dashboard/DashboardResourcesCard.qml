import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Main-tab resource ring choices and compact bar module for this monitor,
// plus the global poll interval. The ring metrics are a scoped list; edits
// replace it with a fresh ordered array so sparse overlays stay valid.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    function metricList(value): var {
        if (Array.isArray(value))
            return value.slice();
        if (value && typeof value === "object" && Array.isArray(value.values))
            return value.values.slice();
        return [];
    }

    function hasMetric(name: string): bool {
        return root.metricList(cfg.dashboard.resources.show).indexOf(name) !== -1;
    }

    function setMetric(name: string, enabled: bool): void {
        const current = root.metricList(cfg.dashboard.resources.show);
        const order = ["cpu", "ram", "storage"];
        const next = order.filter(metric => metric === name ? enabled : current.includes(metric));
        cfg.dashboard.resources.show = next;
    }

    title: "System resources"
    subtitle: "Rings on the main dashboard tab (CPU, RAM, storage) follow this monitor. Storage, network speeds and uptime are sampled only while the dashboard is open."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.resources.intervalMs"
        label: "Poll interval"
        description: "How often CPU, RAM and GPU readings are sampled. Global across monitors."

        SettingsSlider {
            minimum: 500
            maximum: 10000
            step: 250
            decimals: 0
            suffix: " ms"
            value: Config.dashboard.resources.intervalMs
            sliderWidth: 200
            onMoved: value => Config.dashboard.resources.intervalMs = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.resources.show"
        label: "Ring metrics"
        description: "Choose which resource rings appear on the main dashboard tab. Rings keep the CPU, RAM and storage order."

        RowLayout {
            Layout.preferredWidth: 260
            spacing: 8

            Chip {
                label: "CPU"
                selected: root.hasMetric("cpu")
                onClicked: root.setMetric("cpu", !root.hasMetric("cpu"))
            }

            Chip {
                label: "RAM"
                selected: root.hasMetric("ram")
                onClicked: root.setMetric("ram", !root.hasMetric("ram"))
            }

            Chip {
                label: "Storage"
                selected: root.hasMetric("storage")
                onClicked: root.setMetric("storage", !root.hasMetric("storage"))
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.resources.sparklines"
        label: "Sparklines"
        description: "Show mini trend graphs for resource cards on the dashboard."

        M3Switch {
            checked: cfg.dashboard.resources.sparklines
            onToggled: checked => cfg.dashboard.resources.sparklines = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.resources.barModule"
        label: "Compact bar module"
        description: "Show CPU and RAM percentages as two small rings on the bar."

        M3Switch {
            checked: cfg.dashboard.resources.barModule
            onToggled: checked => cfg.dashboard.resources.barModule = checked
        }
    }
}
