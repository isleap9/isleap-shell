import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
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

    FileDialog {
        id: avatarDialog
        title: "Choose a user icon"
        currentFolder: "file://" + Quickshell.env("HOME") + "/Pictures"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.jfif *.avif)"]
        onAccepted: Profile.setAvatar(selectedFile)
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        Item {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            Layout.alignment: Qt.AlignVCenter

            UserAvatar {
                anchors.fill: parent
                diameter: 48
            }

            StateLayer {
                radius: 24
                hovered: avatarMouse.containsMouse
                pressed: avatarMouse.pressed
            }

            MouseArea {
                id: avatarMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: avatarDialog.open()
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
