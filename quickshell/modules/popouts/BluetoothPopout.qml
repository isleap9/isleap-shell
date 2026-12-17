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
    implicitWidth: 300

    function countText(): string {
        const devices = Bluetooth.devices ?? [];
        const total = devices.length;
        const connected = devices.filter(device => device.connected).length;
        const noun = total === 1 ? "device" : "devices";
        if (connected > 0)
            return total + " " + noun + " available (" + connected + " connected)";
        return total + " " + noun + " available";
    }

    PopoutHeading {
        Layout.fillWidth: true
        text: "Bluetooth"
    }

    PopoutToggle {
        Layout.fillWidth: true
        label: "Enabled"
        checked: Bluetooth.enabled
        enabled: Bluetooth.available
        onToggled: checked => Bluetooth.setEnabled(checked)
    }

    PopoutToggle {
        Layout.fillWidth: true
        label: "Discovering"
        checked: Bluetooth.discovering
        enabled: Bluetooth.available && Bluetooth.enabled
        onToggled: checked => Bluetooth.setDiscovering(checked)
    }

    Text {
        Layout.fillWidth: true
        Layout.topMargin: 4
        visible: Bluetooth.available
        text: root.countText()
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    Text {
        Layout.fillWidth: true
        visible: !Bluetooth.available
        text: "Bluetooth unavailable"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    Repeater {
        model: Bluetooth.available ? Bluetooth.devices.slice(0, 5) : []

        delegate: BluetoothDeviceRow {
            required property var modelData

            Layout.fillWidth: true
            device: modelData
        }
    }

    PopoutActionButton {
        Layout.fillWidth: true
        Layout.topMargin: 8
        text: "Open settings"
        icon: "settings"
        onClicked: {
            Popouts.close();
            Settings.page = "services";
            Settings.show();
        }
    }
}
