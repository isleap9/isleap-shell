import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.daemons
import qs.services

// 2-column grid of toggle tiles wired to the live system services.
GridLayout {
    id: root

    columns: 2
    columnSpacing: 10
    rowSpacing: 10

    Tile {
        Layout.fillWidth: true
        Layout.preferredWidth: 100
        Layout.preferredHeight: 64
        checked: Network.wifiEnabled
        icon: Network.wifiEnabled ? "wifi" : "wifi_off"
        label: "Wi-Fi"
        onToggled: Network.toggleWifi()
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredWidth: 100
        Layout.preferredHeight: 64
        checked: Bluetooth.enabled
        icon: Bluetooth.icon
        label: "Bluetooth"
        subtitle: Bluetooth.available ? "" : "Unavailable"
        interactive: Bluetooth.available
        onToggled: Bluetooth.toggle()
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredWidth: 100
        Layout.preferredHeight: 64
        checked: DarkMode.dark
        icon: DarkMode.dark ? "dark_mode" : "light_mode"
        label: "Dark mode"
        interactive: DarkMode.available
        onToggled: DarkMode.toggle()
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredWidth: 100
        Layout.preferredHeight: 64
        checked: NightLight.enabled
        icon: "nightlight"
        label: "Night light"
        subtitle: NightLight.available ? "" : "Unavailable"
        interactive: NightLight.available
        onToggled: NightLight.toggle()
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredWidth: 100
        Layout.preferredHeight: 64
        checked: Notifs.doNotDisturb
        icon: "do_not_disturb_on"
        label: "Do not disturb"
        onToggled: Notifs.toggleDoNotDisturb()
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredWidth: 100
        Layout.preferredHeight: 64
        checked: GameMode.enabled
        icon: "gamepad"
        label: "Game mode"
        interactive: GameMode.available
        onToggled: GameMode.toggle()
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredWidth: 100
        Layout.preferredHeight: 64
        checked: IdleInhibit.active
        icon: "coffee"
        label: "Caffeine"
        subtitle: IdleInhibit.active ? "Staying awake" : "Prevent sleep"
        onToggled: IdleInhibit.toggle()
    }
}
