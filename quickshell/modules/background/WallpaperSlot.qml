import QtQuick
import QtMultimedia

// One wallpaper visual slot: a still image, looping muted video or animated
// GIF. WallpaperCanvas owns visibility/opacity/scale and clears source when a
// slot is retired so decoders are released.
Item {
    id: root

    property string source: ""
    property string kind: "image"
    property bool playing: true

    readonly property bool hasSource: root.source.length > 0
    readonly property bool ready: {
        if (!root.hasSource)
            return false;
        if (root.kind === "video") {
            return video.error === MediaPlayer.NoError
                && (video.hasVideo || video.playbackState !== MediaPlayer.StoppedState || !root.playing);
        }
        if (root.kind === "gif")
            return gif.status === Image.Ready;
        if (root.kind === "image")
            return image.status === Image.Ready;
        return false;
    }
    readonly property bool failed: {
        if (!root.hasSource)
            return false;
        if (root.kind === "video")
            return video.error !== MediaPlayer.NoError;
        if (root.kind === "gif")
            return gif.status === Image.Error;
        if (root.kind === "image")
            return image.status === Image.Error;
        return false;
    }

    function syncPlayback(): void {
        if (root.kind !== "video" || !root.hasSource)
            return;
        if (root.playing)
            video.play();
        else
            video.pause();
    }

    onPlayingChanged: root.syncPlayback()
    onSourceChanged: {
        if (root.source.length === 0) {
            if (root.kind === "video")
                video.stop();
            root.syncPlayback();
        } else {
            root.syncPlayback();
        }
    }
    onKindChanged: root.syncPlayback()
    Component.onCompleted: root.syncPlayback()

    Image {
        id: image

        anchors.fill: parent
        visible: root.kind === "image" && root.hasSource
        source: root.kind === "image" ? root.source : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
    }

    Video {
        id: video

        anchors.fill: parent
        visible: root.kind === "video" && root.hasSource
        source: root.kind === "video" ? root.source : ""
        loops: MediaPlayer.Infinite
        muted: true
        autoPlay: root.kind === "video" && root.playing && root.hasSource
        fillMode: VideoOutput.PreserveAspectCrop
    }

    AnimatedImage {
        id: gif

        anchors.fill: parent
        visible: root.kind === "gif" && root.hasSource
        source: root.kind === "gif" ? root.source : ""
        fillMode: Image.PreserveAspectCrop
        cache: false
        playing: root.kind === "gif" && root.playing && root.hasSource
    }
}
