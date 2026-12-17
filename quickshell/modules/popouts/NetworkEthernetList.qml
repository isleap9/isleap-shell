import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "common"

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 8

    PopoutHeading {
        Layout.fillWidth: true
        text: "Ethernet"
    }

    Text {
        Layout.fillWidth: true
        text: Nmcli.ethernetDevices.length === 1
            ? "1 device available"
            : Nmcli.ethernetDevices.length + " devices available"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    Repeater {
        model: [...Nmcli.ethernetDevices]
            .sort((a, b) => (b.connected - a.connected) || (a.name || "").localeCompare(b.name || ""))
            .slice(0, 8)

        delegate: Item {
            id: deviceRow

            required property var modelData
            readonly property var device: modelData

            Layout.fillWidth: true
            implicitHeight: 36

            RowLayout {
                anchors.fill: parent
                spacing: 8

                MaterialIcon {
                    icon: "cable"
                    size: 20
                    color: deviceRow.device?.connected ? Colors.primary : Colors.on_surface_variant
                }

                Text {
                    Layout.fillWidth: true
                    text: deviceRow.device?.name || "Unknown"
                    elide: Text.ElideRight
                    color: deviceRow.device?.connected ? Colors.primary : Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body
                    font.weight: deviceRow.device?.connected ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                }

                Item {
                    implicitWidth: 28
                    implicitHeight: 28

                    StyledRect {
                        anchors.fill: parent
                        radius: 14
                        color: deviceRow.device?.connected ? Colors.primary : "transparent"
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: deviceRow.device?.connected ? "link_off" : "link"
                        size: 18
                        color: deviceRow.device?.connected ? Colors.on_primary : Colors.on_surface
                    }

                    DashState {
                        anchors.fill: parent
                        radius: 14
                        color: deviceRow.device?.connected ? Colors.on_primary : Colors.on_surface
                        onClicked: {
                            const device = deviceRow.device;
                            if (!device)
                                return;
                            if (device.connected && device.connection)
                                Nmcli.disconnectEthernet(device.connection, () => {});
                            else if (!device.connected)
                                Nmcli.connectEthernet(device.connection || "", device.name || "", () => {});
                        }
                    }
                }
            }
        }
    }
}
