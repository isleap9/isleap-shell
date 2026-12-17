import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// User card on the main dashboard tab: OS logo, avatar (click opens the
// appearance settings page), window manager chip and system uptime.
StyledRect {
    id: root

    radius: Appearance.radii.cardLarge
    color: Colors.surface_container

    RowLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        StyledRect {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 40
            implicitHeight: 40
            radius: 14
            color: Colors.primary_container

            ArchIcon {
                anchors.centerIn: parent
                visible: SystemInfo.isArch
                size: 26
                color: Colors.on_primary_container
            }

            MaterialIcon {
                anchors.centerIn: parent
                visible: !SystemInfo.isArch
                icon: "computer"
                size: 24
                color: Colors.on_primary_container
            }
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 72
            implicitHeight: 72

            UserAvatar {
                anchors.fill: parent
                diameter: 72
            }

            StateLayer {
                radius: 36
                hovered: avatarMouse.containsMouse
                pressed: avatarMouse.pressed
            }

            MouseArea {
                id: avatarMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Settings.showPage("appearance")
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 6

            StyledRect {
                Layout.alignment: Qt.AlignLeft
                implicitWidth: wmRow.implicitWidth + 22
                implicitHeight: 28
                radius: 14
                color: Colors.secondary_container

                Row {
                    id: wmRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "select_window"
                        size: 14
                        color: Colors.on_secondary_container
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Hyprland…"
                        color: Colors.on_secondary_container
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 12
                        font.italic: true
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignLeft
                spacing: 6

                MaterialIcon {
                    icon: "schedule"
                    size: 16
                    color: Colors.tertiary
                }

                Text {
                    text: "up " + SystemInfo.uptimeShort
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                    font.weight: Appearance.fonts.weightMedium
                }
            }
        }
    }
}
