import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Storage card on the Performance tab: ring with percentage and used label
// inside, used / total size, and a pill that cycles through mounted disks.
StyledRect {
    id: root

    radius: 22
    color: Colors.surface_container

    function formatSize(bytes): string {
        const value = Number(bytes) || 0;
        const gib = value / 1073741824;
        if (gib >= 100)
            return Math.round(gib) + " GB";
        if (gib >= 1)
            return gib.toFixed(1) + " GB";
        return Math.round(value / 1048576) + " MB";
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        ArcGauge {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 102
            Layout.preferredHeight: 102
            value: Storage.percent / 100
            strokeWidth: 8
            startAngle: -225
            sweepAngle: 270
            progressColor: Colors.secondary
            trackColor: Colors.surface_container_highest

            ColumnLayout {
                anchors.centerIn: parent
                spacing: -4

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    icon: "hard_drive"
                    size: 16
                    color: Colors.secondary
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(Storage.percent) + "%"
                    color: Colors.secondary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 20
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Used"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 10
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            Text {
                text: "Storage"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 14
                font.weight: Appearance.fonts.weightMedium
            }

            Text {
                Layout.fillWidth: true
                text: Storage.primaryDisk
                    ? root.formatSize(Storage.primaryDisk.used) + " / " + root.formatSize(Storage.primaryDisk.total)
                    : "No disks detected"
                color: Colors.secondary
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
                font.weight: Appearance.fonts.weightMedium
                elide: Text.ElideRight
            }

            Rectangle {
                id: diskPill

                Layout.alignment: Qt.AlignLeft
                Layout.topMargin: 2
                visible: Storage.disks.length > 0
                implicitWidth: Math.min(pillRow.implicitWidth + 18, 132)
                implicitHeight: 26
                radius: 13
                color: Colors.surface_container_high
                clip: true

                Row {
                    id: pillRow
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 88)
                        text: Storage.primaryDisk ? Storage.primaryDisk.mount : ""
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                        elide: Text.ElideMiddle
                    }

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Storage.disks.length > 1
                        icon: "expand_more"
                        size: 14
                        color: Colors.on_surface_variant
                    }
                }

                StateLayer {
                    radius: 13
                    hovered: pillMouse.containsMouse
                    pressed: pillMouse.pressed
                }

                MouseArea {
                    id: pillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Storage.disks.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (Storage.disks.length > 1)
                            Storage.cyclePrimaryDisk();
                    }
                }
            }
        }
    }
}
