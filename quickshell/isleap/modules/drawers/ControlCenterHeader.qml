import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services

// Control center header: avatar, user name, date, settings and power buttons.
Item {
    id: root

    signal settingsRequested
    signal powerRequested

    readonly property string userName: {
        const name = Quickshell.env("USER");
        return name && name.length > 0 ? name : "User";
    }
    readonly property string dateText: Qt.formatDate(clock.date, "dddd, MMMM d")

    implicitHeight: 48

    SystemClock {
        id: clock
        enabled: true
        precision: SystemClock.Minutes
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        StyledRect {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            Layout.alignment: Qt.AlignVCenter
            radius: 24
            color: Colors.primary_container

            MaterialIcon {
                anchors.centerIn: parent
                icon: "person"
                size: 26
                color: Colors.on_primary_container
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.userName
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 16
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.dateText
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                elide: Text.ElideRight
            }
        }

        IconButton {
            Layout.alignment: Qt.AlignVCenter
            diameter: 40
            iconSize: 21
            icon: "settings"
            background: Colors.surface_container_high
            foreground: Colors.on_surface_variant
            onClicked: root.settingsRequested()
        }

        IconButton {
            Layout.alignment: Qt.AlignVCenter
            diameter: 40
            iconSize: 21
            icon: "power_settings_new"
            background: Colors.tertiary_container
            foreground: Colors.on_tertiary_container
            onClicked: root.powerRequested()
        }
    }
}
