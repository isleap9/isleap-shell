import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Header row for section popups: icon, title/subtitle and a close button.
RowLayout {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""

    signal closeRequested

    implicitWidth: 312
    implicitHeight: 40
    spacing: 12

    StyledRect {
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40
        Layout.alignment: Qt.AlignVCenter
        radius: 20
        color: Colors.primary_container

        MaterialIcon {
            anchors.centerIn: parent
            icon: root.icon
            size: 22
            color: Colors.on_primary_container
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 0

        Text {
            Layout.fillWidth: true
            text: root.title
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sectionTitle
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: root.subtitle
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            elide: Text.ElideRight
        }
    }

    IconButton {
        Layout.alignment: Qt.AlignVCenter
        diameter: 32
        iconSize: 18
        icon: "close"
        background: Colors.surface_container_high
        foreground: Colors.on_surface_variant
        onClicked: root.closeRequested()
    }
}
