import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Right panel header: page title/subtitle, per-page reset and close button.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string title: ""
    property string subtitle: ""
    property bool canReset: true

    signal resetRequested
    signal closeRequested

    implicitHeight: 64

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: actions.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            Layout.fillWidth: true
            text: root.title
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.pageTitle
            font.weight: screenTokens.fonts.weightMedium
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: root.subtitle
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            elide: Text.ElideRight
        }
    }

    RowLayout {
        id: actions
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        PillButton {
            visible: root.canReset
            text: "Reset page"
            icon: "restart_alt"
            onClicked: root.resetRequested()
        }

        IconButton {
            diameter: 40
            iconSize: 20
            icon: "close"
            background: Colors.surface_container_high
            foreground: Colors.on_surface_variant
            onClicked: root.closeRequested()
        }
    }
}
