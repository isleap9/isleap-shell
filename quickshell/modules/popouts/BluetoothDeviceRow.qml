import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../services/IconRules.js" as IconRules
import "common"

Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var device: null

    readonly property bool loading: Bluetooth.isLoading(root.device)

    implicitHeight: 36

    RowLayout {
        anchors.fill: parent
        spacing: 8

        MaterialIcon {
            icon: IconRules.bluetoothIcon(root.device?.icon ?? "")
            size: 20
            color: Colors.on_surface
        }

        Text {
            Layout.fillWidth: true
            text: root.device?.name || root.device?.deviceName || root.device?.address || "Bluetooth device"
            elide: Text.ElideRight
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
        }

        MaterialIcon {
            visible: !!(root.device && root.device.connected)
            icon: root.device?.batteryAvailable
                ? IconRules.batteryIcon(root.device.battery, false)
                : "battery_alert"
            size: 18
            color: root.device?.batteryAvailable && Number(root.device.battery) < 0.2
                ? Colors.error
                : Colors.on_surface_variant
        }

        Item {
            implicitWidth: 28
            implicitHeight: 28

            StyledRect {
                anchors.fill: parent
                radius: 14
                color: root.device?.connected ? Colors.primary : "transparent"
            }

            CircularSpinner {
                anchors.centerIn: parent
                size: 18
                running: root.loading
                color: root.device?.connected ? Colors.on_primary : Colors.on_surface
            }

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.device?.connected ? "link_off" : "link"
                size: 18
                color: root.device?.connected ? Colors.on_primary : Colors.on_surface
                opacity: root.loading ? 0 : 1
            }

            DashState {
                anchors.fill: parent
                radius: 14
                color: root.device?.connected ? Colors.on_primary : Colors.on_surface
                disabled: root.loading || !root.device
                onClicked: {
                    if (root.device)
                        root.device.connected = !root.device.connected;
                }
            }
        }

        Item {
            visible: !!(root.device && root.device.paired)
            implicitWidth: 28
            implicitHeight: 28

            MaterialIcon {
                anchors.centerIn: parent
                icon: "delete"
                size: 18
                color: Colors.on_surface_variant
            }

            DashState {
                anchors.fill: parent
                radius: 14
                color: Colors.on_surface_variant
                disabled: !root.device
                onClicked: {
                    if (root.device)
                        root.device.forget();
                }
            }
        }
    }
}
