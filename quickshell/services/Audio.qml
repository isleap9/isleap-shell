pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default audio sink volume and mute state via PipeWire.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool available: !!sink
    readonly property bool muted: !!sink?.audio?.muted
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property int percent: Math.round(volume * 100)

    readonly property string icon: {
        if (!available || muted || volume <= 0.001)
            return "volume_off";
        if (volume < 0.5)
            return "volume_down";
        return "volume_up";
    }

    // PipeWire nodes are unbound by default; binding exposes volume/mute.
    PwObjectTracker {
        objects: [root.sink]
    }

    function setVolume(value: real): void {
        if (sink?.ready && sink?.audio)
            sink.audio.volume = Math.max(0, Math.min(1.5, value));
    }

    function toggleMute(): void {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function increment(step: real): void {
        setVolume(volume + (step || 0.05));
    }

    function decrement(step: real): void {
        setVolume(volume - (step || 0.05));
    }
}
