import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

ColumnLayout {
    id: root

    spacing: 8
    implicitWidth: 320

    readonly property string view: Nmcli.activeEthernet ? "ethernet" : "wireless"

    Loader {
        Layout.fillWidth: true
        sourceComponent: root.view === "ethernet" ? ethernetComp : wirelessComp
    }

    Connections {
        target: Nmcli

        function onPasswordRequired(network) {
            if (Popouts.currentName === "network" && Popouts.screenName !== "")
                Popouts.openPassword(network);
        }
    }

    Component {
        id: wirelessComp
        NetworkWirelessList {}
    }

    Component {
        id: ethernetComp
        NetworkEthernetList {}
    }
}
