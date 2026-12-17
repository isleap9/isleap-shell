pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Animated/video wallpaper background: a layer-shell background window per
// screen shown only when the configured wallpaper is a video or GIF. Static
// images continue to be displayed by awww behind the transparent frame.
PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property var screenCfg: Config.forScreen(root.modelData ? root.modelData.name : "")
    readonly property bool legacyActive: root.animated
        && !(screenCfg.background.enabled && screenCfg.background.wallpaperEnabled)

    screen: modelData
    color: "black"
    visible: root.legacyActive
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "isleap-wallpaper"
    mask: Region {
        width: 0
        height: 0
    }

    readonly property string wallpaper: Config.appearance.wallpaper || ""
    readonly property bool isVideo: /\.(mp4|mkv|webm|mov|avi)$/i.test(root.wallpaper)
    readonly property bool isGif: /\.gif$/i.test(root.wallpaper)
    readonly property bool animated: root.isVideo || root.isGif
    readonly property string sourceUrl: root.wallpaper.length > 0 ? "file://" + encodeURI(root.wallpaper) : ""

    function syncPlayback(): void {
        if (!root.isVideo)
            return;
        if (WallpaperPlayback.playing)
            video.play();
        else
            video.pause();
    }

    Video {
        id: video
        anchors.fill: parent
        visible: root.isVideo
        source: root.isVideo && root.legacyActive ? root.sourceUrl : ""
        loops: MediaPlayer.Infinite
        muted: true
        autoPlay: WallpaperPlayback.playing
        fillMode: VideoOutput.PreserveAspectCrop

        Component.onCompleted: root.syncPlayback()
        Connections {
            target: WallpaperPlayback
            function onPlayingChanged() {
                root.syncPlayback();
            }
        }
    }

    AnimatedImage {
        anchors.fill: parent
        visible: root.isGif
        source: root.isGif && root.legacyActive ? root.sourceUrl : ""
        fillMode: Image.PreserveAspectCrop
        cache: false
        playing: root.isGif && WallpaperPlayback.playing
    }
}
