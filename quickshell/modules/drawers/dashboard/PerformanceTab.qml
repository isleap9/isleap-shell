import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "common"
import "widgets"

// Performance tab matching the reference layout: CPU + GPU hero cards on the
// first row, storage + network + memory cards on the second row, an optional
// battery tank column on laptops, and a 700px centered placeholder when every
// widget is toggled off.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true

    readonly property var perf: screenCfg.dashboard.performance
    readonly property bool showCpu: root.perf.showCpu !== false
    readonly property bool showGpu: root.perf.showGpu !== false && SysMon.gpuAvailable
    readonly property bool showMemory: root.perf.showMemory !== false
    readonly property bool showStorage: root.perf.showStorage !== false
    readonly property bool showNetwork: root.perf.showNetwork !== false
    readonly property bool showBattery: root.perf.showBattery !== false && Battery.available
    readonly property bool placeholderVisible: !root.showCpu && !root.showGpu && !root.showMemory
        && !root.showStorage && !root.showNetwork && !root.showBattery

    implicitWidth: root.placeholderVisible ? 700 : content.implicitWidth
    implicitHeight: root.placeholderVisible ? placeholder.implicitHeight + 28 * 2 : content.implicitHeight

    ColumnLayout {
        id: placeholder

        anchors.centerIn: parent
        visible: root.placeholderVisible
        spacing: 12

        DIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "tune"
            size: 36 * 2
            color: Colors.on_surface_variant
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -8
            text: "No widgets enabled"
            size: 22
            weight: Font.Medium
            color: Colors.on_surface
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            text: "Enable widgets in the dashboard settings"
            size: 12
            color: Colors.on_surface_variant
        }
    }

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        visible: !root.placeholderVisible
        spacing: 12

        ColumnLayout {
            id: mainColumn

            Layout.fillWidth: true
            spacing: 12

            RowLayout {
                spacing: 12
                visible: root.showCpu || root.showGpu

                HeroCard {
                    visible: root.showCpu
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    icon: "memory"
                    label: "CPU"
                    subLabel: SysMon.cpuName.length > 0 ? SysMon.cpuName : "Processor"
                    usage: SysMon.cpuPercent / 100
                    temperature: SysMon.cpuTemp
                    accent: Colors.primary
                }

                HeroCard {
                    visible: root.showGpu
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    icon: "desktop_windows"
                    label: "GPU"
                    subLabel: SysMon.gpuName.length > 0 ? SysMon.gpuName : "Graphics card"
                    usage: SysMon.gpuPercent / 100
                    temperature: SysMon.gpuTemp
                    accent: Colors.secondary
                }
            }

            RowLayout {
                spacing: 12
                visible: root.showStorage || root.showNetwork || root.showMemory

                StorageCard {
                    visible: root.showStorage
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                NetworkCard {
                    visible: root.showNetwork
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                MemoryCard {
                    visible: root.showMemory
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }

        BatteryTank {
            visible: root.showBattery
            Layout.fillWidth: false
            Layout.fillHeight: true
        }
    }
}
