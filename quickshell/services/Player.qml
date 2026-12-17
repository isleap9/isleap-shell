pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.config
import "PlayerHelpers.js" as Helpers

// Active MPRIS player: prefers whatever is currently playing, then the
// default player identity, then a paused player, then the first registered.
Singleton {
    id: root

    readonly property var players: Mpris.players?.values ?? []
    property var manualPlayer: null
    readonly property var player: Helpers.pickActivePlayer(
        root.players,
        root.manualPlayer,
        Config.services.defaultPlayer,
        id => Helpers.resolveIdentity(id, Config.services.playerAliases),
        MprisPlaybackState.Stopped
    )

    property string _lastToastKey: ""

    readonly property bool available: !!player
    readonly property string identity: player ? Helpers.resolveIdentity(player.identity || "", Config.services.playerAliases) : ""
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
    readonly property string artUrl: player ? Helpers.resolveArtUrl(player.trackArtUrl || "", player.metadata?.["xesam:url"] || "") : ""
    readonly property bool playing: player ? !!player.isPlaying : false
    readonly property bool canPrevious: player ? !!player.canGoPrevious : false
    readonly property bool canNext: player ? !!player.canGoNext : false
    readonly property bool canToggle: player ? !!player.canTogglePlaying : false
    readonly property bool canSeek: player ? !!player.canSeek : false
    readonly property real length: player ? (player.length || 0) : 0
    readonly property bool shuffleSupported: player ? !!player.shuffleSupported : false
    readonly property bool shuffle: player ? !!player.shuffle : false
    readonly property bool loopSupported: player ? !!player.loopSupported : false
    readonly property int loopState: player ? player.loopState : MprisLoopState.None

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
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor((total % 3600) / 60);
        const secs = total % 60;
        if (hours > 0)
            return hours + ":" + String(minutes).padStart(2, "0") + ":" + String(secs).padStart(2, "0");
        return minutes + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function refreshPosition(): void {
        if (root.player)
            root.player.positionChanged();
        root.tick++;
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

    function seekTo(seconds: real): void {
        const lengthValue = root.length;
        if (lengthValue <= 0)
            return;
        root.seek(Math.max(0, Math.min(1, seconds / lengthValue)));
    }

    function toggleShuffle(): void {
        if (player && player.shuffleSupported)
            player.shuffle = !player.shuffle;
    }

    // Cycle the manually selected MPRIS player (SplitButton on the Media tab).
    function selectNextPlayer(): void {
        const list = root.players;
        if (!list || list.length < 2)
            return;
        const currentIndex = list.indexOf(root.player);
        root.manualPlayer = list[(currentIndex + 1) % list.length];
    }

    // None -> Track -> Playlist -> None, matching the usual player order.
    function cycleLoop(): void {
        if (!player || !player.loopSupported)
            return;
        if (player.loopState === MprisLoopState.None)
            player.loopState = MprisLoopState.Track;
        else if (player.loopState === MprisLoopState.Track)
            player.loopState = MprisLoopState.Playlist;
        else
            player.loopState = MprisLoopState.None;
    }

    function nowPlayingKey(): string {
        return root.identity + "|" + root.title + "|" + root.artist;
    }

    function maybeToastNowPlaying(): void {
        if (!root.available || root.title.length === 0 || root.artist.length === 0)
            return;
        const key = root.nowPlayingKey();
        if (key === root._lastToastKey)
            return;
        root._lastToastKey = key;
        if (Config.utilities.toasts.nowPlaying)
            Toaster.toast(root.title, root.artist, "music_note", "info");
    }

    Component.onCompleted: root._lastToastKey = root.nowPlayingKey()

    Connections {
        target: root
        function onTitleChanged(): void { toastDebounce.restart(); }
        function onArtistChanged(): void { toastDebounce.restart(); }
        function onPlayerChanged(): void {
            toastDebounce.stop();
            root._lastToastKey = root.nowPlayingKey();
        }
    }

    Timer {
        id: toastDebounce
        interval: 250
        repeat: false
        onTriggered: root.maybeToastNowPlaying()
    }

    // MPRIS position is not reactive by default; nudge it once a second while
    // playing so the progress bar and elapsed time stay current.
    Timer {
        interval: 1000
        repeat: true
        running: root.available && root.playing
        onTriggered: root.refreshPosition()
    }

    IpcHandler {
        target: "mpris"

        function play(): void {
            if (root.player)
                root.player.play();
        }

        function pause(): void {
            if (root.player)
                root.player.pause();
        }

        function playPause(): void {
            root.toggle();
        }

        function stop(): void {
            if (root.player)
                root.player.stop();
        }

        function next(): void {
            root.next();
        }

        function previous(): void {
            root.previous();
        }

        function list(): string {
            return root.players.map(p => p.identity || "Unknown").join("\n");
        }

        function getActive(field: string): string {
            if (!root.player)
                return "";
            switch (field) {
            case "trackTitle":
                return root.title;
            case "trackArtist":
                return root.artist;
            case "trackAlbum":
                return root.album;
            case "position":
                return String(Math.floor(root.position));
            case "length":
                return String(Math.floor(root.length));
            case "identity":
                return root.identity;
            case "status":
                return root.playing ? "Playing" : (root.player.playbackState === MprisPlaybackState.Stopped ? "Stopped" : "Paused");
            default:
                return "";
            }
        }

        function info(): string {
            return JSON.stringify({
                title: root.title,
                artist: root.artist,
                album: root.album,
                position: Math.floor(root.position),
                length: Math.floor(root.length),
                identity: root.identity,
                status: root.playing ? "Playing" : (root.available ? "Paused" : "Stopped")
            });
        }
    }
}
