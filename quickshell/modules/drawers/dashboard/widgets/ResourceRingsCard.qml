import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Vertical stack of small resource rings on the main dashboard tab. Which
// rings appear follows Config.dashboard.resources.show (cpu, gpu, ram,
// storage); the GPU ring is hidden when nvidia-smi is unavailable.
StyledRect {
    id: root

    radius: Appearance.radii.card
    color: Colors.surface_container

    readonly property var metricOrder: ["cpu", "gpu", "ram", "storage"]
    readonly property var enabledMetrics: {
        const show = Config.dashboard.resources.show ?? [];
        return root.metricOrder.filter(metric => show.includes(metric) && (metric !== "gpu" || SysMon.gpuAvailable));
    }

    function ringValue(metric): real {
        switch (metric) {
        case "cpu":
            return SysMon.cpuPercent / 100;
        case "gpu":
            return SysMon.gpuPercent / 100;
        case "ram":
            return SysMon.ramPercent / 100;
        case "storage":
            return Storage.percent / 100;
        default:
            return 0;
        }
    }

    function ringColor(metric): color {
        switch (metric) {
        case "cpu":
            return Colors.primary;
        case "gpu":
            return Colors.tertiary;
        case "ram":
            return Colors.secondary;
        case "storage":
            return Colors.secondary;
        default:
            return Colors.primary;
        }
    }

    function ringIcon(metric): string {
        switch (metric) {
        case "cpu":
            return "memory";
        case "gpu":
            return "developer_board";
        case "ram":
            return "memory_alt";
        case "storage":
            return "hard_disk";
        default:
            return "monitoring";
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 10

        Repeater {
            model: root.enabledMetrics

            ArcGauge {
                id: ring

                required property string modelData

                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 58
                Layout.preferredHeight: 58
                value: root.ringValue(ring.modelData)
                strokeWidth: 6
                progressColor: root.ringColor(ring.modelData)
                trackColor: Colors.surface_container_highest

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: root.ringIcon(ring.modelData)
                    size: 20
                    color: root.ringColor(ring.modelData)
                }
            }
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            visible: root.enabledMetrics.length === 0
            icon: "monitoring"
            size: 28
            color: Colors.on_surface_variant
        }
    }
}
