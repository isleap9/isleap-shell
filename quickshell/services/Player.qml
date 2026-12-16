pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Active MPRIS player: prefers whatever is currently playing, then a paused
// player, then the first registered player.
Singleton {
    id: root

    readonly property var players: Mpris.players?.values ?? []
    readonly property var player: {
        const list = root.players;
        if (!list || list.length === 0)
            return null;
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying)
                return list[i];
        }
        for (let i = 0; i < list.length; i++) {
            if (list[i].playbackState !== MprisPlaybackState.Stopped)
                return list[i];
        }
        return list[0];
    }

    readonly property bool available: !!player
    readonly property string identity: player ? (player.identity || "") : ""
    readonly property string title: {
        if (!player)
            return "";
        return player.trackTitle || player.identity || "Unknown Title";
    }
    readonly property string artist: {
        if (!player)
            return "";
        return player.trackArtist || player.trackAlbumArtist || player.trackAlbum || "";
    }
    readonly property string album: player ? (player.trackAlbum || "") : ""
    readonly property string artUrl: player ? (player.trackArtUrl || "") : ""
    readonly property bool playing: player ? !!player.isPlaying : false
    readonly property bool canPrevious: player ? !!player.canGoPrevious : false
    readonly property bool canNext: player ? !!player.canGoNext : false
    readonly property bool canToggle: player ? !!player.canTogglePlaying : false
    readonly property bool canSeek: player ? !!player.canSeek : false
    readonly property real length: player ? (player.length || 0) : 0

    property int tick: 0

    readonly property real position: {
        const revision = root.tick;
        if (revision < 0)
            return 0;
        return player ? (player.position || 0) : 0;
    }

    readonly property real progress: length > 0.001
        ? Math.max(0, Math.min(1, position / length))
        : 0
    readonly property string positionText: formatTime(position)
    readonly property string lengthText: formatTime(length)

    function formatTime(seconds): string {
        const total = Math.max(0, Math.floor(Number(seconds) || 0));
        const minutes = Math.floor(total / 60);
        const secs = total % 60;
        return minutes + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function toggle(): void {
        if (player && player.canTogglePlaying)
            player.togglePlaying();
    }

    function next(): void {
        if (player && player.canGoNext)
            player.next();
    }

    function previous(): void {
        if (player && player.canGoPrevious)
            player.previous();
    }

    function seek(fraction: real): void {
        if (!player || !player.canSeek)
            return;
        const target = Math.max(0, Math.min(1, Number(fraction) || 0));
        const lengthValue = root.length;
        if (lengthValue <= 0)
            return;
        if (player.positionSupported && player.canControl)
            player.position = target * lengthValue;
        else
            player.seek(target * lengthValue - root.position);
    }

    // MPRIS position is not reactive by default; nudge it once a second while
    // playing so the progress bar and elapsed time stay current.
    Timer {
        interval: 1000
        repeat: true
        running: root.available && root.playing
        onTriggered: {
            if (root.player)
                root.player.positionChanged();
            root.tick++;
        }
    }
}
