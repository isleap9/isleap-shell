import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Shown above a per-screen page when the selected monitor's override files
// could not be parsed; editing stays disabled until they are fixed.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    visible: SettingsScope.isScreen && SettingsScope.error.length > 0
    implicitWidth: 600
    implicitHeight: root.visible ? box.implicitHeight : 0

    StyledRect {
        id: box

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        implicitHeight: content.implicitHeight + 24
        radius: 16
        color: Colors.error_container

        RowLayout {
            id: content

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.topMargin: 12
            spacing: 12

            MaterialIcon {
                Layout.alignment: Qt.AlignTop
                icon: "warning"
                size: 22
                color: Colors.on_error_container
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    text: "Monitor overrides could not be loaded — editing is disabled until the file is fixed"
                    color: Colors.on_error_container
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                    font.weight: screenTokens.fonts.weightMedium
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: SettingsScope.error
                    color: Colors.on_error_container
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: "~/.config/isleap-shell/monitors/" + SettingsScope.screen + "/config.json or tokens.json"
                    color: Colors.on_error_container
                    opacity: 0.85
                    font.family: screenTokens.fonts.mono
                    font.pixelSize: screenTokens.fonts.caption
                    elide: Text.ElideMiddle
                }
            }
        }
    }
}
