import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Vertical folding clock card on the main dashboard tab: HH / ••• / mm, with
// optional seconds and AM/PM when the bar clock uses the 12h format.
StyledRect {
    id: root

    radius: Appearance.radii.card
    color: Colors.surface_container

    property date now: new Date()

    readonly property bool twelveHour: Config.bar.clockFormat === "12h"
    readonly property string hourStr: {
        const h = root.now.getHours();
        if (!root.twelveHour)
            return String(h).padStart(2, "0");
        return String(h % 12 === 0 ? 12 : h % 12).padStart(2, "0");
    }
    readonly property string minuteStr: String(root.now.getMinutes()).padStart(2, "0")
    readonly property string secondStr: String(root.now.getSeconds()).padStart(2, "0")
    readonly property string amPmStr: root.now.getHours() < 12 ? "AM" : "PM"

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: -6

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.hourStr
            color: Colors.secondary
            font.family: Appearance.fonts.ui
            font.pixelSize: 32
            font.weight: Font.DemiBold
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "•••"
            color: Colors.primary
            font.family: Appearance.fonts.ui
            font.pixelSize: 26
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.minuteStr
            color: Colors.secondary
            font.family: Appearance.fonts.ui
            font.pixelSize: 32
            font.weight: Font.DemiBold
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            visible: Config.dashboard.showClockSeconds
            text: "•••"
            color: Colors.primary
            font.family: Appearance.fonts.ui
            font.pixelSize: 24
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            visible: Config.dashboard.showClockSeconds
            text: root.secondStr
            color: Colors.secondary
            font.family: Appearance.fonts.ui
            font.pixelSize: 28
            font.weight: Font.DemiBold
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            visible: root.twelveHour
            text: root.amPmStr
            color: Colors.primary
            font.family: Appearance.fonts.ui
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }
    }
}
