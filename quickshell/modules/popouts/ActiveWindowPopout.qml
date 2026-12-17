import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 8
    implicitWidth: 400

    readonly property var client: Hypr.activeToplevel
    readonly property bool hasClient: !!root.client

    ColumnLayout {
        visible: !root.hasClient
        Layout.alignment: Qt.AlignHCenter
        spacing: 6

        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "web_asset_off"
            size: 40
            color: Colors.outline
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "No active window"
            color: Colors.outline
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
        }
    }

    ColumnLayout {
        visible: root.hasClient
        Layout.fillWidth: true
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Item {
                implicitWidth: 36
                implicitHeight: 36

                Image {
                    id: appIcon
                    anchors.centerIn: parent
                    width: 36
                    height: 36
                    source: Hypr.activeEntry?.icon ? Quickshell.iconPath(Hypr.activeEntry.icon, "image-missing") : ""
                    sourceSize: Qt.size(72, 72)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    visible: status === Image.Ready && source != ""
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !appIcon.visible
                    icon: "apps"
                    size: 24
                    color: Colors.on_surface
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: root.client?.title ?? ""
                    elide: Text.ElideRight
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body
                    font.weight: screenTokens.fonts.weightMedium
                }

                Text {
                    Layout.fillWidth: true
                    text: root.client?.lastIpcObject?.class ?? ""
                    elide: Text.ElideRight
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                }
            }

            IconButton {
                diameter: 32
                iconSize: 20
                icon: "chevron_right"
                background: Colors.surface_container_high
                foreground: Colors.on_surface
                onClicked: Popouts.detach("winfo")
            }
        }

        ClippingWrapperRectangle {
            id: previewClip
            Layout.fillWidth: true
            Layout.preferredHeight: previewView.implicitHeight > 0 ? previewView.implicitHeight : 225
            visible: root.hasClient && !!root.client?.wayland
            radius: 16
            color: Colors.surface_container_highest

            ScreencopyView {
                id: previewView
                anchors.centerIn: parent
                captureSource: root.client?.wayland ?? null
                live: visible
                constraintSize: Qt.size(400, 400)
            }
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.preferredHeight: 180
            visible: root.hasClient && !(root.client?.wayland)
            radius: 16
            color: Colors.surface_container_highest

            MaterialIcon {
                anchors.centerIn: parent
                icon: "web_asset_off"
                size: 32
                color: Colors.on_surface_variant
            }
        }
    }
}
