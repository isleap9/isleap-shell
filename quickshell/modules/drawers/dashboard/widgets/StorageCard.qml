import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"
import "../common/Units.js" as Units

// Storage card matching the reference: 48px rounded surfaceContainer card,
// secondary-color 270-degree ring (hard_drive icon, percentage, "Used") with
// a 160px-minimum text column (title, used / total in GiB) and a tonal split
// button below showing the selected mount that cycles through disks on click.
StyledRect {
    id: root

    readonly property color accent: Colors.secondary
    readonly property real percentage: Storage.percent / 100

    radius: 48
    color: Colors.surface_container
    implicitWidth: layout.implicitWidth + 28 * 2
    implicitHeight: layout.implicitHeight + 16 * 2

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: 28
        spacing: 0

        RowLayout {
            id: row

            Layout.alignment: Qt.AlignHCenter
            spacing: 16

            DashCircularProgress {
                id: ring

                fgColour: root.accent
                bgColour: Colors.secondary_container
                value: root.percentage
                implicitSize: storageText.implicitHeight + thickness + 16 * 2
                width: implicitSize
                height: implicitSize
                startAngle: -225
                sweepAngle: 270
                strokeWidth: 8
                spacing: 8

                ColumnLayout {
                    id: storageText

                    anchors.centerIn: parent
                    spacing: 0

                    DIcon {
                        Layout.alignment: Qt.AlignHCenter
                        icon: "hard_drive"
                        size: 18
                        color: root.accent
                    }

                    DText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Units.percentOne(root.percentage)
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

            ColumnLayout {
                Layout.minimumWidth: 160
                spacing: 4

                DText {
                    text: "Storage"
                    size: 16
                    weight: Font.Medium
                    color: Colors.on_surface
                }

                DText {
                    text: Storage.primaryDisk
                        ? Units.formatKibUsage(Storage.primaryDisk.used, Storage.primaryDisk.total)
                        : "No disks detected"
                    size: 16
                    color: root.accent
                }
            }
        }

        DashSplitButton {
            Layout.alignment: Qt.AlignHCenter
            tonal: true
            disabled: Storage.disks.length === 0
            icon: "storage"
            text: Storage.primaryDisk ? Storage.primaryDisk.mount : "No disks"
            minLeftWidth: row.implicitWidth * 0.6
            onClicked: Storage.cyclePrimaryDisk()
        }
    }
}
