import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../services/PopoutHelpers.js" as Helpers
import "../../services/NmcliParse.js" as Parse
import "../../services/IconRules.js" as IconRules
import "common"

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 8

    PopoutHeading {
        Layout.fillWidth: true
        text: "Wireless"
    }

    PopoutToggle {
        Layout.fillWidth: true
        label: "Enabled"
        checked: Nmcli.wifiEnabled
        enabled: Nmcli.available
        onToggled: checked => Nmcli.setWifiEnabled(checked)
    }

    Text {
        Layout.fillWidth: true
        text: Nmcli.networks.length === 1
            ? "1 network available"
            : Nmcli.networks.length + " networks available"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    Text {
        Layout.fillWidth: true
        visible: !Nmcli.available
        text: "NetworkManager unavailable"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    Repeater {
        model: Helpers.sortNetworksForPopout(Nmcli.networks).slice(0, 8)

        delegate: Item {
            id: networkRow

            required property var modelData
            readonly property var net: modelData
            readonly property bool secure: Parse.securityRequiresPassword(net?.security ?? "")

            Layout.fillWidth: true
            implicitHeight: 36

            RowLayout {
                anchors.fill: parent
                spacing: 8

                MaterialIcon {
                    icon: IconRules.networkIcon(networkRow.net?.signal ?? 0, false)
                    size: 20
                    color: networkRow.net?.active ? Colors.primary : Colors.on_surface_variant
                }

                MaterialIcon {
                    visible: networkRow.secure
                    icon: "lock"
                    size: 16
                    color: Colors.on_surface_variant
                }

                Text {
                    Layout.fillWidth: true
                    text: networkRow.net?.ssid ?? ""
                    elide: Text.ElideRight
                    color: networkRow.net?.active ? Colors.primary : Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body
                    font.weight: networkRow.net?.active ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                }

                Item {
                    implicitWidth: 28
                    implicitHeight: 28

                    StyledRect {
                        anchors.fill: parent
                        radius: 14
                        color: networkRow.net?.active ? Colors.primary : "transparent"
                    }

                    CircularSpinner {
                        anchors.centerIn: parent
                        size: 18
                        running: networkRow.net?.connecting ?? false
                        color: networkRow.net?.active ? Colors.on_primary : Colors.on_surface
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: networkRow.net?.active ? "link_off" : "link"
                        size: 18
                        color: networkRow.net?.active ? Colors.on_primary : Colors.on_surface
                        opacity: networkRow.net?.connecting ? 0 : 1
                    }

                    DashState {
                        anchors.fill: parent
                        radius: 14
                        color: networkRow.net?.active ? Colors.on_primary : Colors.on_surface
                        disabled: (networkRow.net?.connecting ?? false) || !Nmcli.wifiEnabled
                        onClicked: {
                            const net = networkRow.net;
                            if (!net)
                                return;
                            if (net.active) {
                                Nmcli.disconnectFromNetwork();
                            } else if (net.saved || !networkRow.secure) {
                                Nmcli.connect(net.ssid, "");
                            } else {
                                Popouts.openPassword(net);
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.topMargin: 4
        implicitHeight: 40

        StyledRect {
            anchors.fill: parent
            radius: 20
            color: Colors.primary_container
        }

        RowLayout {
            anchors.centerIn: parent
            spacing: 8
            opacity: Nmcli.scanning ? 0 : 1

            MaterialIcon {
                icon: "wifi_find"
                size: 20
                color: Colors.on_primary_container
            }

            Text {
                text: "Rescan networks"
                color: Colors.on_primary_container
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        CircularSpinner {
            anchors.centerIn: parent
            size: 20
            running: Nmcli.scanning
            color: Colors.on_primary_container
        }

        DashState {
            anchors.fill: parent
            radius: 20
            color: Colors.on_primary_container
            disabled: Nmcli.scanning || !Nmcli.wifiEnabled || !Nmcli.available
            onClicked: Nmcli.rescanWifi()
        }
    }
}
