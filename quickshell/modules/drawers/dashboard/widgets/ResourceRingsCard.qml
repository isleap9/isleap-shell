import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"

// Vertical stack of circular resource rings on the main dashboard tab:
// CPU (memory icon, primary), RAM (memory_alt, tertiary) and storage
// (hard_disk, secondary), each with a thick 6px progress ring and an end dot.
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true

    readonly property var metricOrder: ["cpu", "ram", "storage"]
    readonly property var enabledMetrics: {
        const show = screenCfg.dashboard.resources.show ?? [];
        return root.metricOrder.filter(metric => show.includes(metric));
    }

    radius: 16
    color: Colors.surface_container
    implicitWidth: layout.implicitWidth + 32

    function ringValue(metric): real {
        switch (metric) {
        case "cpu":
            return SysMon.cpuPercent / 100;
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
        case "ram":
            return Colors.tertiary;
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
        case "ram":
            return "memory_alt";
        case "storage":
            return "hard_disk";
        default:
            return "monitoring";
        }
    }

    ColumnLayout {
        id: layout

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 16
        anchors.bottomMargin: 16
        spacing: 12

        Repeater {
            model: root.enabledMetrics

            DashCircularProgress {
                id: ring

                required property string modelData

                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: true
                implicitSize: height
                strokeWidth: 6
                spacing: 8
                fgColour: root.ringColor(ring.modelData)
                bgColour: Colors.secondary_container
                value: root.ringValue(ring.modelData)

                DIcon {
                    anchors.centerIn: parent
                    icon: root.ringIcon(ring.modelData)
                    size: 24
                    color: root.ringColor(ring.modelData)
                }
            }
        }

        DIcon {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            visible: root.enabledMetrics.length === 0
            icon: "monitoring"
            size: 24
            color: Colors.on_surface_variant
        }
    }
}
