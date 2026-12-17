import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Memory card on the Performance tab: open-bottom ring with percentage and
// used label inside, plus used / total GB below.
StyledRect {
    id: root

    radius: 22
    color: Colors.surface_container

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 2

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6

            MaterialIcon {
                icon: "memory_alt"
                size: 18
                color: Colors.tertiary
            }

            Text {
                text: "Memory"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 14
                font.weight: Appearance.fonts.weightMedium
            }
        }

        ArcGauge {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            Layout.preferredWidth: 108
            Layout.preferredHeight: 108
            Layout.maximumWidth: 108
            Layout.maximumHeight: 108
            value: SysMon.ramPercent / 100
            strokeWidth: 8
            startAngle: -225
            sweepAngle: 270
            progressColor: Colors.tertiary
            trackColor: Colors.surface_container_highest

            ColumnLayout {
                anchors.centerIn: parent
                spacing: -4

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(SysMon.ramPercent) + "%"
                    color: Colors.tertiary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 24
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Used"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 11
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: SysMon.ramUsedGb.toFixed(1) + " / " + SysMon.ramTotalGb.toFixed(1) + " GB"
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: 12
            font.weight: Appearance.fonts.weightMedium
        }
    }
}
