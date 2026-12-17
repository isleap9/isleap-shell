import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"
import "../common/Units.js" as Units

// Memory card matching the reference: 12px rounded surfaceContainer card,
// memory_alt header, 270-degree tertiary ring with percentage and "Used"
// inside, and used / total GiB below.
StyledRect {
    id: root

    readonly property color accent: Colors.tertiary

    radius: 12
    color: Colors.surface_container
    implicitWidth: layout.implicitWidth + 32 * 2
    implicitHeight: layout.implicitHeight + 16 * 2

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: 4

        RowLayout {
            Layout.leftMargin: -4
            spacing: 8

            DIcon {
                icon: "memory_alt"
                size: 18
                fill: 1
                weight: 600
                color: root.accent
            }

            DText {
                text: "Memory"
                size: 16
                weight: Font.Medium
                color: Colors.on_surface
            }
        }

        DashCircularProgress {
            Layout.topMargin: 16
            Layout.alignment: Qt.AlignHCenter
            implicitSize: innerUsage.implicitHeight + thickness + 20 * 2
            width: implicitSize
            height: implicitSize
            value: SysMon.ramPercent / 100
            startAngle: -225
            sweepAngle: 270
            strokeWidth: 8
            spacing: 8
            bgColour: Colors.secondary_container
            fgColour: root.accent

            ColumnLayout {
                id: innerUsage

                anchors.centerIn: parent
                anchors.verticalCenterOffset: 4
                spacing: 0

                DText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Units.percentOne(SysMon.ramPercent / 100)
                    size: 22
                    weight: Font.Medium
                    color: root.accent
                }

                DText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Used"
                    size: 12
                    color: Colors.on_surface_variant
                }
            }
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            text: Units.formatKibUsage(SysMon.ramUsedGb * 1073741824, SysMon.ramTotalGb * 1073741824)
            size: 14
            color: Colors.on_surface
        }
    }
}
