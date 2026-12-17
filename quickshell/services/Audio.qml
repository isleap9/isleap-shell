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

    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool sourceAvailable: !!source
    readonly property bool sourceMuted: !!source?.audio?.muted
    readonly property real sourceVolume: source?.audio?.volume ?? 0

    readonly property string micIcon: {
        if (!sourceAvailable || sourceMuted || sourceVolume <= 0.001)
            return "mic_off";
        return "mic";
    }

    readonly property string outputName: sink
        ? (sink.description || sink.nickname || sink.name || "Audio output")
        : "No audio output"

    // All audio output nodes, so the audio popup can switch between speakers,
    // headsets and monitor outputs.
    readonly property var sinks: {
        const nodes = Pipewire.nodes?.values ?? [];
        return nodes.filter(node => !!node && node.isSink && !node.isStream);
    }

    readonly property string icon: {
        if (!available || muted || volume <= 0.001)
            return "volume_off";
        if (volume < 0.5)
            return "volume_down";
        return "volume_up";
    }

    // PipeWire nodes are unbound by default; binding exposes volume/mute and
    // device metadata. Track every output sink so the popup can list them.
    PwObjectTracker {
        objects: {
            const list = [];
            if (root.sink)
                list.push(root.sink);
            if (root.source)
                list.push(root.source);
            for (const node of root.sinks) {
                if (!list.includes(node))
                    list.push(node);
            }
            return list;
        }
    }

    function setVolume(value: real): void {
        if (sink?.ready && sink?.audio)
            sink.audio.volume = Math.max(0, Math.min(1.5, value));
    }

    function setSink(node): void {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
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
