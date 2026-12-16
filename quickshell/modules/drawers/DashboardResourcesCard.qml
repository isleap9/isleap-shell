import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Resource half of the dashboard: CPU/GPU/RAM ring gauges and sparkline.
StyledRect {
    id: root

    radius: Appearance.radii.card
    color: Colors.surface_container

    readonly property bool showCpu: (Config.dashboard.resources.show ?? []).includes("cpu")
    readonly property bool showGpu: (Config.dashboard.resources.show ?? []).includes("gpu")
    readonly property bool showRam: (Config.dashboard.resources.show ?? []).includes("ram")
    readonly property bool gpuShown: root.showGpu && SysMon.gpuAvailable
    readonly property bool hasRings: root.showCpu || root.gpuShown || root.showRam

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "System resources"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.sectionTitle
                font.weight: Appearance.fonts.weightMedium
            }

            Text {
                visible: !root.hasRings
                text: "No rings enabled"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            ColumnLayout {
                visible: root.showCpu
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                spacing: 4

                RingGauge {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 104
                    implicitHeight: 104
                    value: SysMon.cpuPercent
                    thickness: 10
                    progressColor: Colors.primary
                    trackColor: Colors.surface_container_highest
                    labelSize: 20
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "CPU"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: SysMon.cpuTemp >= 0
                        ? Math.round(SysMon.cpuTemp) + "°C"
                        : "—"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                }
            }

            ColumnLayout {
                visible: root.gpuShown
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                spacing: 4

                RingGauge {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 104
                    implicitHeight: 104
                    value: SysMon.gpuPercent
                    thickness: 10
                    progressColor: Colors.tertiary
                    trackColor: Colors.surface_container_highest
                    labelSize: 20
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "GPU"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(SysMon.gpuTemp) + "°C · "
                        + (SysMon.gpuMemUsed / 1024).toFixed(1) + " GB"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                }
            }

            ColumnLayout {
                visible: root.showRam
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                spacing: 4

                RingGauge {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 104
                    implicitHeight: 104
                    value: SysMon.ramPercent
                    thickness: 10
                    progressColor: Colors.secondary
                    trackColor: Colors.surface_container_highest
                    labelSize: 20
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "RAM"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: SysMon.ramUsedGb.toFixed(1) + " / "
                        + SysMon.ramTotalGb.toFixed(1) + " GB"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                }
            }
        }

        ColumnLayout {
            visible: Config.dashboard.resources.sparklines
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Row {
                    spacing: 5

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: Colors.primary
                    }

                    Text {
                        text: "CPU"
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                    }
                }

                Row {
                    visible: root.gpuShown
                    spacing: 5

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: Colors.tertiary
                    }

                    Text {
                        text: "GPU"
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "last 60 s"
                    color: Colors.outline
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 11
                }
            }

            Sparkline {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                cpuData: SysMon.cpuHistory
                gpuData: SysMon.gpuHistory
                showGpu: root.gpuShown
                maxSamples: SysMon.maxSamples
                cpuColor: Colors.primary
                gpuColor: Colors.tertiary
            }
        }
    }
}
