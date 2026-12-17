pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../../services/UtilitiesHelpers.js" as UtilitiesHelpers

// Configurable grid of quick toggle buttons wired to live shell services.
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    readonly property var knownIds: [
        "wifi", "bluetooth", "mic", "settings",
        "gameMode", "wallpaperPlaying", "dnd", "vpn"
    ]
    readonly property var visibleToggles: UtilitiesHelpers.visibleQuickToggles(
        screenCfg.utilities.quickToggles,
        Vpn.selectedProvider.length > 0
    )
    readonly property int splitIndex: Math.ceil(root.visibleToggles.length / 2)
    readonly property bool needExtraRow: root.visibleToggles.length > 6
    readonly property var row1: root.needExtraRow
        ? root.visibleToggles.slice(0, root.splitIndex)
        : root.visibleToggles
    readonly property var row2: root.needExtraRow
        ? root.visibleToggles.slice(root.splitIndex)
        : []

    implicitHeight: layout.implicitHeight + 32
    radius: screenTokens.radii.card
    color: Colors.surface_container

    function iconFor(toggleId, active): string {
        switch (toggleId) {
        case "wifi":
            return active ? "wifi" : "wifi_off";
        case "bluetooth":
            return Bluetooth.icon;
        case "mic":
            return active ? "mic" : "mic_off";
        case "settings":
            return "settings";
        case "gameMode":
            return "gamepad";
        case "wallpaperPlaying":
            return "smart_display";
        case "dnd":
            return "notifications_off";
        case "vpn":
            return "vpn_key";
        default:
            return "help";
        }
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12

        Text {
            Layout.fillWidth: true
            text: "Quick toggles"
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: 15
            font.weight: Font.Medium
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        ToggleRow {
            Layout.alignment: Qt.AlignHCenter
            entries: root.row1
        }

        ToggleRow {
            Layout.alignment: Qt.AlignHCenter
            visible: root.needExtraRow
            entries: root.row2
        }
    }

    component ToggleRow: Row {
        id: toggleRow

        property var entries: []
        spacing: 8

        Repeater {
            model: toggleRow.entries

            delegate: QuickToggleButton {
                id: button

                required property var modelData
                readonly property string toggleId: modelData && modelData.id ? String(modelData.id) : ""

                visible: root.knownIds.indexOf(toggleId) !== -1
                icon: root.iconFor(toggleId, checked)
                isToggle: toggleId !== "settings"
                checked: {
                    switch (toggleId) {
                    case "wifi":
                        return Nmcli.wifiEnabled;
                    case "bluetooth":
                        return Bluetooth.enabled;
                    case "mic":
                        return Audio.sourceAvailable && !Audio.sourceMuted;
                    case "settings":
                        return false;
                    case "gameMode":
                        return GameMode.enabled;
                    case "wallpaperPlaying":
                        return WallpaperPlayback.playing;
                    case "dnd":
                        return screenCfg.notifications.doNotDisturb;
                    case "vpn":
                        return Vpn.connected && Vpn.status.state !== "needs-auth" && Vpn.status.state !== "error";
                    default:
                        return false;
                    }
                }
                interactive: {
                    switch (toggleId) {
                    case "bluetooth":
                        return Bluetooth.available;
                    case "mic":
                        return Audio.sourceAvailable;
                    case "gameMode":
                        return GameMode.available;
                    case "vpn":
                        return !Vpn.connecting && !Vpn.disconnecting;
                    default:
                        return true;
                    }
                }
                onClicked: {
                    switch (toggleId) {
                    case "wifi":
                        Nmcli.toggleWifi();
                        break;
                    case "bluetooth":
                        Bluetooth.toggle();
                        break;
                    case "mic":
                        if (Audio.source && Audio.source.audio)
                            Audio.source.audio.muted = !Audio.sourceMuted;
                        break;
                    case "settings":
                        Drawers.close();
                        Settings.show();
                        break;
                    case "gameMode":
                        GameMode.toggle();
                        break;
                    case "wallpaperPlaying":
                        WallpaperPlayback.playing = !WallpaperPlayback.playing;
                        break;
                    case "dnd":
                        Notifs.toggleDoNotDisturb();
                        break;
                    case "vpn":
                        Vpn.toggle();
                        break;
                    }
                }
            }
        }
    }
}
