import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Bluetooth section: adapter toggle, scan control and paired/available devices.
ColumnLayout {
    id: root

    spacing: 12

    readonly property int visibleRows: Math.min(Bluetooth.devices.length, 5)
    readonly property real listHeight: visibleRows > 0
        ? visibleRows * 52 + (visibleRows - 1) * 6
        : 0

    Component.onCompleted: {
        if (Bluetooth.enabled)
            Bluetooth.startScan();
    }

    Connections {
        target: Bluetooth
        function onEnabledChanged() {
            if (Bluetooth.enabled)
                Bluetooth.startScan();
        }
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredHeight: 64
        checked: Bluetooth.enabled
        icon: Bluetooth.icon
        label: "Bluetooth"
        subtitle: !Bluetooth.available
            ? "Unavailable"
            : (Bluetooth.discovering ? "Scanning..." : (Bluetooth.connected ? "Connected" : "Ready"))
        interactive: Bluetooth.available
        onToggled: Bluetooth.toggle()
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2

        Text {
            Layout.fillWidth: true
            text: "Devices"
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            font.weight: Font.Medium
        }

        Text {
            visible: Bluetooth.enabled && Bluetooth.devices.length > 0
            text: Bluetooth.devices.length + " found"
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
        }

        IconButton {
            diameter: 28
            iconSize: 16
            icon: "refresh"
            background: Colors.surface_container_high
            foreground: Colors.on_surface_variant
            enabled: Bluetooth.enabled
            onClicked: Bluetooth.startScan()
        }
    }

    ListView {
        id: deviceList

        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        visible: Bluetooth.enabled && root.listHeight > 0
        spacing: 6
        clip: true
        model: Bluetooth.devices
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        delegate: PopupRow {
            id: deviceRow

            required property var modelData

            width: deviceList.width
            height: 52
            icon: root.iconFor(deviceRow.modelData)
            title: deviceRow.modelData.name || deviceRow.modelData.deviceName || deviceRow.modelData.address || "Bluetooth device"
            subtitle: root.subtitleFor(deviceRow.modelData)
            selected: deviceRow.modelData.connected
            trailingIcon: deviceRow.modelData.connected
                ? "check"
                : (deviceRow.modelData.pairing ? "hourglass_top" : (deviceRow.modelData.paired ? "link" : "add"))
            onClicked: root.handleDevice(deviceRow.modelData)
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !Bluetooth.available
        text: "Bluetooth is unavailable"
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }

    Text {
        Layout.fillWidth: true
        visible: Bluetooth.available && !Bluetooth.enabled
        text: "Turn on Bluetooth to see devices."
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }

    Text {
        Layout.fillWidth: true
        visible: Bluetooth.enabled && Bluetooth.devices.length === 0
        text: Bluetooth.discovering ? "Scanning for devices..." : "No devices found"
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }

    function subtitleFor(device): string {
        if (!device)
            return "";
        if (device.pairing)
            return "Pairing...";
        if (device.connected) {
            if (device.batteryAvailable)
                return "Connected · " + Math.round(device.battery) + "%";
            return "Connected";
        }
        if (device.paired)
            return "Paired";
        return "Available";
    }

    function iconFor(device): string {
        const icon = String(device?.icon ?? "").toLowerCase();
        if (icon.indexOf("headset") !== -1 || icon.indexOf("headphone") !== -1 || icon.indexOf("audio") !== -1)
            return "headphones";
        if (icon.indexOf("phone") !== -1)
            return "smartphone";
        if (icon.indexOf("mouse") !== -1)
            return "mouse";
        if (icon.indexOf("keyboard") !== -1)
            return "keyboard";
        if (icon.indexOf("gamepad") !== -1 || icon.indexOf("joystick") !== -1)
            return "sports_esports";
        return "devices_other";
    }

    function handleDevice(device): void {
        if (!device)
            return;
        if (device.connected) {
            device.disconnect();
        } else if (device.pairing) {
            device.cancelPair();
        } else if (device.paired) {
            device.connect();
        } else {
            device.pair();
        }
    }
}
