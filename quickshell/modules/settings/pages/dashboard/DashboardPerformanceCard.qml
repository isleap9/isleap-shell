import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Performance tab widget visibility for this monitor. Every switch edits the
// active scope through SettingsScope.config.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Performance tab widgets"
    subtitle: "Choose which cards appear on the Performance tab. GPU is hidden automatically when nvidia-smi is unavailable; the battery tank only appears on laptops."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.performance.showCpu"
        label: "CPU card"
        description: "Usage ring, processor name, temperature and load bar."

        M3Switch {
            checked: cfg.dashboard.performance.showCpu
            onToggled: checked => cfg.dashboard.performance.showCpu = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.performance.showGpu"
        label: "GPU card"
        description: "NVIDIA utilization, model name, temperature and load bar."

        M3Switch {
            checked: cfg.dashboard.performance.showGpu
            onToggled: checked => cfg.dashboard.performance.showGpu = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.performance.showMemory"
        label: "Memory card"
        description: "RAM ring with used / total GB."

        M3Switch {
            checked: cfg.dashboard.performance.showMemory
            onToggled: checked => cfg.dashboard.performance.showMemory = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.performance.showStorage"
        label: "Storage card"
        description: "Primary disk ring with used / total size and disk selector pill."

        M3Switch {
            checked: cfg.dashboard.performance.showStorage
            onToggled: checked => cfg.dashboard.performance.showStorage = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.performance.showNetwork"
        label: "Network card"
        description: "Download/upload graph, current speeds and session totals from /proc/net/dev."

        M3Switch {
            checked: cfg.dashboard.performance.showNetwork
            onToggled: checked => cfg.dashboard.performance.showNetwork = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.performance.showBattery"
        label: "Battery tank"
        description: "Vertical battery level card on laptops."

        M3Switch {
            checked: cfg.dashboard.performance.showBattery
            onToggled: checked => cfg.dashboard.performance.showBattery = checked
        }
    }
}
