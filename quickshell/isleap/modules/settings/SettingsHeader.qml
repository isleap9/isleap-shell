import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Right panel header: page title/subtitle and the window close button.
Item {
    id: root

    property string title: ""
    property string subtitle: ""

    signal closeRequested

    implicitHeight: 64

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: closeButton.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            Layout.fillWidth: true
            text: root.title
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.pageTitle
            font.weight: Appearance.fonts.weightMedium
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: root.subtitle
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
            elide: Text.ElideRight
        }
    }

    IconButton {
        id: closeButton
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        iconSize: 20
        icon: "close"
        background: Colors.surface_container_high
        foreground: Colors.on_surface_variant
        onClicked: root.closeRequested()
    }
}
