import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import "../../../../services/AssetPaths.js" as AssetPaths
import "../common"

// Tall media mini-card on the main dashboard tab, matching the reference:
// cover art in a rotating cookie-12 shape inside a wavy half-circle progress
// arc, title/album/artist stack and previous / play / next buttons.
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true
    readonly property bool hasPlayer: Player.available
    readonly property string titleText: root.hasPlayer ? (Player.title || "Unknown title") : "No media"
    readonly property string albumText: root.hasPlayer ? (Player.album || "Unknown album") : "No media"
    readonly property string artistText: root.hasPlayer ? (Player.artist || "Unknown artist") : "No media"
    readonly property string mediaGifPath: AssetPaths.resolvePath(screenCfg.paths.mediaGif, Quickshell.env("HOME"))
    readonly property string mediaGifUrl: root.mediaGifPath !== "" ? AssetPaths.assetUrl(screenCfg.paths.mediaGif, Quickshell.env("HOME")) : ""
    readonly property bool hasMediaGif: root.mediaGifUrl !== "" && mediaGifFile.exists && root.paneActive

    signal mediaClicked

    radius: 56
    color: Colors.surface_container

    FileView {
        id: mediaGifFile
        path: root.paneActive ? root.mediaGifPath : ""
        blockLoading: false
        printErrors: false
        property bool exists: false
        onPathChanged: exists = false
        onLoaded: exists = true
        onLoadFailed: exists = false
    }

    Item {
        id: media

        anchors.fill: parent

        DashCircularProgress {
            id: prog

            anchors.centerIn: cover
            implicitSize: cover.width + 4 + media.progThickness * 2
            width: implicitSize
            height: implicitSize
            strokeWidth: 6
            spacing: 8
            fgColour: Colors.primary
            bgColour: Colors.secondary_container
            startAngle: -90 - sweepAngle / 2
            sweepAngle: 180
            value: Player.length > 0 ? (Player.position % Player.length) / Player.length : 0
            wavy: true
            waveFrequency: 8
            waveDuration: 2000
            wavePaused: !Player.playing
        }

        readonly property real progThickness: 6 * (1 + 0.5) * 2

        CoverShape {
            id: cover

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 12 + 4 + media.progThickness
            anchors.leftMargin: 12 + 4 + media.progThickness
            anchors.rightMargin: 12 + 4 + media.progThickness
            implicitHeight: width
            height: width
            shape: "Cookie12Sided"
            source: Player.artUrl
            playing: Player.playing && root.paneActive

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.mediaClicked()
            }
        }

        DText {
            id: title

            anchors.top: cover.bottom
            anchors.topMargin: 12
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 32
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.titleText
            color: Colors.primary
            size: 14
            weight: Font.Medium
            animate: true
        }

        DText {
            id: album

            anchors.top: title.bottom
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 32
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.albumText
            color: Colors.outline
            size: 12
            animate: true
        }

        DText {
            id: artist

            anchors.top: album.bottom
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 32
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.artistText
            color: Colors.secondary
            size: 12
            animate: true
        }

        MediaControls {
            id: controls

            compact: true
            anchors.top: artist.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
        }

        AnimatedImage {
            anchors.top: controls.bottom
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.bottomMargin: 14
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            visible: root.hasMediaGif
            playing: Player.playing && root.paneActive
            source: root.hasMediaGif ? root.mediaGifUrl : ""
            speed: Audio.beatTracker.bpm / Math.max(1, screenCfg.general.mediaGifSpeedAdjustment)
            asynchronous: true
            fillMode: Image.PreserveAspectFit
        }
    }
}
