import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Temporary page shown for nav entries whose controls arrive in a later step.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string pageTitle: ""
    property string pageIcon: "construction"

    spacing: 16

    Card {
        Layout.fillWidth: true

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            spacing: 12

            StyledRect {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 72
                Layout.preferredHeight: 72
                radius: 36
                color: Colors.surface_container_highest

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: root.pageIcon
                    size: 32
                    color: Colors.on_surface_variant
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.pageTitle.length > 0 ? root.pageTitle : "Coming soon"
                horizontalAlignment: Text.AlignHCenter
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: 18
                font.weight: screenTokens.fonts.weightMedium
            }

            Text {
                Layout.fillWidth: true
                text: "This page is wired up in the next step. The Bar and Appearance pages are ready now."
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }
        }
    }
}
