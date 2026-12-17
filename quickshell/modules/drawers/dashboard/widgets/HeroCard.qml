import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// CPU/GPU hero card on the Performance tab: usage ring around the icon,
// name and model, big usage percentage and a temperature bar.
StyledRect {
    id: root

    property string icon: "memory"
    property string title: "CPU"
    property string subLabel: ""
    property real usage: 0
    property real temperature: -1
    property color accent: Colors.primary
    property var history: []

    radius: 22
    color: Colors.surface_container

    readonly property bool hot: root.temperature > 90

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ArcGauge {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 62
                implicitHeight: 62
                value: root.usage / 100
                strokeWidth: 6
                progressColor: root.accent
                trackColor: Colors.surface_container_highest

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: root.icon
                    size: 24
                    color: root.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                Text {
                    text: root.title
                    color: root.accent
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 16
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.fillWidth: true
                    text: root.subLabel
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: -2

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: "Usage"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 11
                }

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: Math.round(root.usage) + "%"
                    color: root.accent
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 28
                    font.weight: Appearance.fonts.weightMedium
                }
            }
        }

        Sparkline {
            Layout.fillWidth: true
            Layout.preferredHeight: 16
            Layout.maximumHeight: 16
            visible: Config.dashboard.resources.sparklines
            cpuData: root.history
            gpuData: []
            showGpu: false
            maxSamples: SysMon.maxSamples
            cpuColor: root.accent
            gridColor: Colors.surface_container_highest
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialIcon {
                icon: root.hot ? "thermometer_alert" : "thermometer"
                size: 18
                color: root.hot ? Colors.error : root.accent
            }

            Text {
                text: root.temperature >= 0 ? Math.round(root.temperature) + "°C" : "--°C"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 13
                font.weight: Appearance.fonts.weightMedium
            }

            Item {
                Layout.fillWidth: true
                height: 6

                Rectangle {
                    anchors.fill: parent
                    radius: 3
                    color: Colors.surface_container_highest
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * Math.max(0, Math.min(1, root.temperature / 100))
                    radius: 3
                    color: root.hot ? Colors.error : root.accent
                    visible: root.temperature >= 0
                }
            }
        }
    }
}
