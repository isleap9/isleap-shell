pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Wayland
import qs.config

// Animated/video wallpaper background: a layer-shell background window per
// screen shown only when the configured wallpaper is a video or GIF. Static
// images continue to be displayed by awww behind the transparent frame.
PanelWindow {
    id: root

    required property ShellScreen modelData

    screen: modelData
    color: "black"
    visible: root.animated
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

    Video {
        anchors.fill: parent
        visible: root.isVideo
        source: root.isVideo ? root.sourceUrl : ""
        loops: MediaPlayer.Infinite
        muted: true
        autoPlay: true
        fillMode: VideoOutput.PreserveAspectCrop
    }

    AnimatedImage {
        anchors.fill: parent
        visible: root.isGif
        source: root.isGif ? root.sourceUrl : ""
        fillMode: Image.PreserveAspectCrop
        cache: false
        playing: root.isGif
    }
}
