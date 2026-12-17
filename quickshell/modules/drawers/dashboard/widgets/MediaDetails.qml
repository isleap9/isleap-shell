import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"

// "Now Playing" column on the Media tab, matching the reference: 22pt title,
// 16pt artist and secondary-color album, seek row with wavy pill slider and
// fixed-width time labels, and the tonal/filled transport control row.
ColumnLayout {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true

    readonly property real lengthValue: Player.length || 0
    readonly property bool hasUnknownLength: root.lengthValue > 2147483647 || root.lengthValue <= 0

    function lengthStr(length): string {
        if (length < 0)
            return "-1:-1";
        const hours = Math.floor(length / 3600);
        const mins = Math.floor((length % 3600) / 60);
        const secs = Math.floor(length % 60).toString().padStart(2, "0");
        if (hours > 0)
            return hours + ":" + mins.toString().padStart(2, "0") + ":" + secs;
        return mins + ":" + secs;
    }

    spacing: 4

    Timer {
        interval: Math.max(100, screenCfg.dashboard.mediaUpdateInterval || 500)
        repeat: true
        running: root.paneActive && Player.playing
        onTriggered: Player.refreshPosition()
    }

    DText {
        id: titleText

        Layout.fillWidth: true
        text: Player.available ? (Player.title || "Unknown title") : ""
        size: 22
        weight: Font.Medium
        color: Colors.on_surface
        elide: Text.ElideRight
        animate: true
    }

    DText {
        Layout.fillWidth: true
        text: Player.available ? (Player.artist || "Unknown artist") : ""
        size: 16
        weight: Font.Medium
        color: Colors.on_surface_variant
        elide: Text.ElideRight
        animate: true
    }

    DText {
        Layout.fillWidth: true
        text: Player.available ? (Player.album || "Unknown album") : ""
        size: 16
        weight: Font.Medium
        color: Colors.secondary
        elide: Text.ElideRight
        animate: true
    }

    RowLayout {
        Layout.topMargin: 32
        Layout.fillWidth: true
        spacing: 8

        DText {
            id: timeMetrics

            visible: false
            size: 12
            weight: Font.Medium
            text: Player.available
                ? root.lengthStr(Math.max(Player.position, root.hasUnknownLength ? 0 : root.lengthValue)).replace(/[1-9]/g, "0")
                : "00:00"
        }

        DText {
            Layout.preferredWidth: timeMetrics.implicitWidth
            horizontalAlignment: Text.AlignHCenter
            text: positionSlider.dragging
                ? root.lengthStr(positionSlider.dragValue * root.lengthValue)
                : root.lengthStr(Player.available ? Player.position : -1)
            color: Colors.on_surface_variant
            size: 12
            weight: Font.Medium
        }

        DashSlider {
            id: positionSlider

            Layout.fillWidth: true
            value: Player.available && root.lengthValue > 0 ? Player.position / root.lengthValue : 0
            interactive: Player.available && Player.canSeek && !root.hasUnknownLength
            wavy: true
            animateWave: Player.playing && root.paneActive
            waveFrequency: 5
            waveDuration: 2000
            onReleased: fraction => {
                if (Player.available && Player.canSeek)
                    Player.seek(fraction);
            }
        }

        DText {
            Layout.preferredWidth: timeMetrics.implicitWidth
            horizontalAlignment: Text.AlignHCenter
            text: root.hasUnknownLength && Player.available ? "--:--" : root.lengthStr(Player.available ? root.lengthValue : -1)
            color: Colors.on_surface_variant
            size: 12
            weight: Font.Medium
        }
    }

    MediaControls {
        Layout.topMargin: 20
        Layout.fillWidth: true
    }
}
