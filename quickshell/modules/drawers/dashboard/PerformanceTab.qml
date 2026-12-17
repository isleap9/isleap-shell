import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "widgets"

// Performance tab: CPU/GPU hero cards, memory, storage, network graph and an
// optional battery tank. Each widget can be toggled in Settings → Dashboard.
Item {
    id: root

    readonly property var perf: Config.dashboard.performance
    readonly property bool showCpu: root.perf.showCpu !== false
    readonly property bool showGpu: root.perf.showGpu !== false && SysMon.gpuAvailable
    readonly property bool showMemory: root.perf.showMemory !== false
    readonly property bool showStorage: root.perf.showStorage !== false
    readonly property bool showNetwork: root.perf.showNetwork !== false
    readonly property bool showBattery: root.perf.showBattery !== false && Battery.available
    readonly property bool anyVisible: root.showCpu || root.showGpu || root.showMemory
        || root.showStorage || root.showNetwork || root.showBattery

    implicitWidth: 824
    implicitHeight: root.anyVisible ? 350 : 196

    RowLayout {
        anchors.fill: parent
        visible: root.anyVisible
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 142
                Layout.maximumHeight: 142
                Layout.fillHeight: false
                spacing: 12
                visible: root.showCpu || root.showGpu

                HeroCard {
                    visible: root.showCpu
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    icon: "memory"
                    title: "CPU"
                    subLabel: SysMon.cpuName.length > 0 ? SysMon.cpuName : "Processor"
                    usage: SysMon.cpuPercent
                    temperature: SysMon.cpuTemp
                    accent: Colors.primary
                    history: SysMon.cpuHistory
                }

                HeroCard {
                    visible: root.showGpu
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    icon: "developer_board"
                    title: "GPU"
                    subLabel: SysMon.gpuName.length > 0 ? SysMon.gpuName : "Graphics card"
                    usage: SysMon.gpuPercent
                    temperature: SysMon.gpuTemp
                    accent: Colors.secondary
                    history: SysMon.gpuHistory
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 120
                spacing: 12
                visible: root.showMemory || root.showStorage || root.showNetwork

                MemoryCard {
                    visible: root.showMemory
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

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
            }
        }

        BatteryTank {
            visible: root.showBattery
            Layout.preferredWidth: 132
            Layout.fillHeight: true
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: !root.anyVisible
        spacing: 8

        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "tune"
            size: 48
            color: Colors.on_surface_variant
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "No widgets enabled"
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: 18
            font.weight: Appearance.fonts.weightMedium
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Enable widgets in Settings → Dashboard"
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
        }
    }
}
