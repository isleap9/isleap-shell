import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"

// Vertical folding clock card: HH / ••• / mm with tight negative margins,
// optional seconds (dots + ss) and optional AM/PM when the bar clock uses the
// 12-hour format. Numbers use the configured UI font at 28pt DemiBold.
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true
    property date now: new Date()

    readonly property bool twelveHour: screenCfg.bar.clockFormat === "12h"
    readonly property bool showSeconds: screenCfg.dashboard.showClockSeconds
    readonly property string hourStr: {
        const h = root.now.getHours();
        if (!root.twelveHour)
            return String(h).padStart(2, "0");
        return String(h % 12 === 0 ? 12 : h % 12).padStart(2, "0");
    }
    readonly property string minuteStr: String(root.now.getMinutes()).padStart(2, "0")
    readonly property string secondStr: String(root.now.getSeconds()).padStart(2, "0")
    readonly property string amPmStr: root.now.getHours() < 12 ? "AM" : "PM"

    radius: 16
    color: Colors.surface_container

    Timer {
        interval: 1000
        repeat: true
        running: root.visible
        onTriggered: root.now = new Date()
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        DText {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: -(font.pointSize * 0.4)
            text: root.hourStr
            color: Colors.secondary
            size: 28
            weight: Font.DemiBold
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            text: "•••"
            color: Colors.primary
            size: 28 * 0.9
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -(font.pointSize * 0.4)
            text: root.minuteStr
            color: Colors.secondary
            size: 28
            weight: Font.DemiBold
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -((28 * 0.9) * 0.4)
            visible: root.showSeconds
            text: "•••"
            color: Colors.primary
            size: 28 * 0.9
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -(28 * 0.4)
            visible: root.showSeconds
            text: root.secondStr
            color: Colors.secondary
            size: 28
            weight: Font.DemiBold
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            visible: root.twelveHour
            text: root.amPmStr
            color: Colors.primary
            size: 18
            weight: Font.DemiBold
        }
    }
}
