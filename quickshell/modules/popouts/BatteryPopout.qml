import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services
import "../../services/PopoutHelpers.js" as Helpers

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 12
    implicitWidth: 250

    readonly property var dev: UPower.displayDevice
    readonly property var profileValues: [
        PowerProfile.PowerSaver,
        PowerProfile.Balanced,
        PowerProfile.Performance
    ]

    function formatSeconds(seconds): string {
        return Helpers.formatDuration(Math.max(0, Math.round(Number(seconds) || 0)));
    }

    function profileName(profile): string {
        switch (profile) {
        case PowerProfile.Balanced:
            return "Balanced";
        case PowerProfile.Performance:
            return "Performance";
        case PowerProfile.PowerSaver:
            return "Power saver";
        default:
            return "Unknown";
        }
    }

    function degradationText(reason): string {
        switch (reason) {
        case PerformanceDegradationReason.HighTemperature:
            return "The device is too hot";
        case PerformanceDegradationReason.LapDetected:
            return "The device is on a lap";
        default:
            return "Unknown reason";
        }
    }

    function selectedIndex(): int {
        const p = PowerProfiles.profile;
        if (p === PowerProfile.PowerSaver)
            return 0;
        if (p === PowerProfile.Performance)
            return 2;
        return 1;
    }

    function remainingText(): string {
        const dev = root.dev;
        if (dev && dev.isLaptopBattery)
            return "Remaining: " + Math.round((dev.percentage ?? 0) * 100) + "%";
        return "No battery detected";
    }

    function statusText(): string {
        const dev = root.dev;
        if (!dev || !dev.isLaptopBattery)
            return "Power profile: " + root.profileName(PowerProfiles.profile);
        if (UPower.onBattery) {
            const time = root.formatSeconds(dev.timeToEmpty);
            return time ? "Time remaining: " + time : "Calculating remaining battery life...";
        }
        if ((dev.timeToFull ?? 0) > 0)
            return "Time until charged: " + root.formatSeconds(dev.timeToFull);
        if (Math.round((dev.percentage ?? 0) * 100) === 100)
            return "Fully charged!";
        return "Calculating time until charged...";
    }

    Text {
        Layout.fillWidth: true
        text: root.remainingText()
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
    }

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: root.statusText()
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
    }

    StyledRect {
        Layout.fillWidth: true
        visible: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
        implicitHeight: warning.implicitHeight + 24
        radius: 16
        color: Colors.error

        ColumnLayout {
            id: warning
            anchors.centerIn: parent
            spacing: 4

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6

                MaterialIcon {
                    icon: "warning"
                    size: 18
                    color: Colors.on_error
                }

                Text {
                    text: "Performance degraded"
                    color: Colors.on_error
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.sectionTitle
                    font.weight: screenTokens.fonts.weightMedium
                }

                MaterialIcon {
                    icon: "warning"
                    size: 18
                    color: Colors.on_error
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.degradationText(PowerProfiles.degradationReason)
                color: Colors.on_error
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }
        }
    }

    StyledRect {
        id: profiles

        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 128
        implicitHeight: 44
        radius: height / 2
        color: Colors.surface_container_highest

        StyledRect {
            id: indicator
            width: 40
            height: 36
            y: 4
            x: 4 + root.selectedIndex() * 40
            radius: height / 2
            color: Colors.primary

            Behavior on x {
                Anim {}
            }
        }

        Repeater {
            model: 3

            delegate: Item {
                id: profileButton

                required property int index

                x: 4 + index * 40
                y: 4
                width: 40
                height: 36

                readonly property bool selected: PowerProfiles.profile === root.profileValues[index]

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: ["energy_savings_leaf", "balance", "rocket_launch"][profileButton.index]
                    size: 22
                    color: profileButton.selected ? Colors.on_primary : Colors.on_surface_variant

                    Behavior on color {
                        CAnim {}
                    }
                }

                DashState {
                    anchors.fill: parent
                    radius: 18
                    color: profileButton.selected ? Colors.on_primary : Colors.on_surface
                    onClicked: PowerProfiles.profile = root.profileValues[profileButton.index]
                }
            }
        }
    }
}
