import QtQuick
import QtMultimedia
import Quickshell.Io

// One wallpaper visual slot: a still image, looping muted video or animated
// GIF. WallpaperCanvas owns visibility/opacity/scale and clears source when a
// slot is retired so decoders are released.
Item {
    id: root

    property string source: ""
    property string kind: "image"
    property bool playing: true

    readonly property string localPath: {
        const value = String(root.source ?? "");
        if (!value.startsWith("file://"))
            return value;
        try {
            return decodeURIComponent(value.slice(7));
        } catch (error) {
            return value.slice(7);
        }
    }
    property bool _checking: false
    property bool _checked: false
    property bool _exists: false
    property string _checkedPath: ""

    readonly property bool hasSource: root.source.length > 0
    readonly property bool ready: {
        if (!root.hasSource || !root._exists)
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
        if (root._checked && !root._exists)
            return true;
        if (root.kind === "video")
            return video.error !== MediaPlayer.NoError;
        if (root.kind === "gif")
            return gif.status === Image.Error;
        if (root.kind === "image")
            return image.status === Image.Error;
        return false;
    }

    function _checkSource(): void {
        const path = root.localPath;
        if (root.source.length === 0 || path.length === 0 || root._checking) {
            if (root.source.length === 0 || path.length === 0) {
                root._checked = true;
                root._exists = false;
                root._checkedPath = "";
            }
            return;
        }
        root._checking = true;
        root._checked = false;
        root._exists = false;
        root._checkedPath = path;
        checkProc.command = ["test", "-f", path];
        checkProc.running = true;
    }

    function _recheckIfNeeded(): void {
        const path = root.localPath;
        if (root._checking)
            return;
        if (root.source.length === 0 || path.length === 0) {
            root._checked = true;
            root._exists = false;
            root._checkedPath = "";
            return;
        }
        if (root._checked && root._checkedPath === path)
            return;
        root._checkSource();
    }

    function syncPlayback(): void {
        if (root.kind !== "video" || !root.hasSource || !root._exists)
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
        }
        root._recheckIfNeeded();
        root.syncPlayback();
    }
    onKindChanged: root.syncPlayback()
    Component.onCompleted: {
        root._recheckIfNeeded();
        root.syncPlayback();
    }

    Image {
        id: image

        anchors.fill: parent
        visible: root.kind === "image" && root.hasSource
        source: root.kind === "image" && root._exists ? root.source : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
    }

    Video {
        id: video

        anchors.fill: parent
        visible: root.kind === "video" && root.hasSource
        source: root.kind === "video" && root._exists ? root.source : ""
        loops: MediaPlayer.Infinite
        muted: true
        autoPlay: root.kind === "video" && root.playing && root.hasSource && root._exists
        fillMode: VideoOutput.PreserveAspectCrop
    }

    AnimatedImage {
        id: gif

        anchors.fill: parent
        visible: root.kind === "gif" && root.hasSource
        source: root.kind === "gif" && root._exists ? root.source : ""
        fillMode: Image.PreserveAspectCrop
        cache: false
        playing: root.kind === "gif" && root.playing && root.hasSource && root._exists
    }

    Process {
        id: checkProc
        command: []
        onExited: (exitCode, exitStatus) => {
            root._checking = false;
            if (root.source.length > 0 && root._checkedPath === root.localPath) {
                root._checked = true;
                root._exists = exitCode === 0;
                root.syncPlayback();
            } else {
                root._checked = false;
                root._exists = false;
                root._recheckIfNeeded();
            }
        }
    }
}
