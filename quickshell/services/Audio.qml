pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.config

// Default audio sink/source state via PipeWire plus per-app streams, device
// switching and change toasts. Also exposes the cava visualiser provider.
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

    property string previousSinkName: ""
    property string previousSourceName: ""

    readonly property var cava: Cava
    readonly property var beatTracker: BeatTracker

    readonly property string micIcon: {
        if (!sourceAvailable || sourceMuted || sourceVolume <= 0.001)
            return "mic_off";
        return "mic";
    }

    readonly property string outputName: sink
        ? (sink.description || sink.nickname || sink.name || "Audio output")
        : "No audio output"

    // All audio nodes; tracked below so their audio interfaces stay bound.
    readonly property var sinks: {
        const nodes = Pipewire.nodes?.values ?? [];
        return nodes.filter(node => !!node && node.isSink && !node.isStream);
    }

    readonly property var sources: {
        const nodes = Pipewire.nodes?.values ?? [];
        return nodes.filter(node => !!node && !node.isSink && !node.isStream && !!node.audio);
    }

    readonly property var streams: {
        const nodes = Pipewire.nodes?.values ?? [];
        return nodes.filter(node => !!node && node.isStream && !!node.audio);
    }

    readonly property string icon: {
        if (!available || muted || volume <= 0.001)
            return "volume_off";
        if (volume < 0.5)
            return "volume_down";
        return "volume_up";
    }

    function deviceName(node): string {
        return node ? (node.description || node.name || "Unknown audio device") : "Unknown audio device";
    }

    function setVolume(value: real): void {
        if (sink?.ready && sink?.audio)
            sink.audio.volume = Math.max(0, Math.min(1.5, value));
    }

    function setSink(node): void {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setAudioSink(node): void {
        root.setSink(node);
    }

    function setAudioSource(node): void {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }

    function cycleNextAudioOutput(): void {
        const list = root.sinks;
        if (!list || list.length === 0)
            return;
        const index = list.indexOf(root.sink);
        const next = list[(index + 1) % list.length];
        if (next && next !== root.sink)
            root.setSink(next);
    }

    function toggleMute(): void {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function increment(step): void {
        const amount = (step === undefined || step === null) ? (Config.services.audioIncrement || 0.1) : step;
        root.setVolume(root.volume + amount);
    }

    function decrement(step): void {
        const amount = (step === undefined || step === null) ? (Config.services.audioIncrement || 0.1) : step;
        root.setVolume(root.volume - amount);
    }

    function setSourceVolume(value: real): void {
        if (source?.ready && source?.audio)
            source.audio.volume = Math.max(0, Math.min(1, value));
    }

    function incrementSourceVolume(amount): void {
        const step = (amount === undefined || amount === null) ? (Config.services.audioIncrement || 0.1) : amount;
        root.setSourceVolume(root.sourceVolume + step);
    }

    function decrementSourceVolume(amount): void {
        const step = (amount === undefined || amount === null) ? (Config.services.audioIncrement || 0.1) : amount;
        root.setSourceVolume(root.sourceVolume - step);
    }

    function setStreamVolume(stream, value: real): void {
        if (stream?.audio)
            stream.audio.volume = Math.max(0, Math.min(1, value));
    }

    function setStreamMuted(stream, muted: bool): void {
        if (stream?.audio)
            stream.audio.muted = !!muted;
    }

    function getStreamVolume(stream): real {
        return stream?.audio?.volume ?? 0;
    }

    function getStreamMuted(stream): bool {
        return !!stream?.audio?.muted;
    }

    function getStreamName(stream): string {
        if (!stream)
            return "Unknown application";
        const appName = stream.properties ? stream.properties["application.name"] : "";
        return appName || stream.description || stream.name || "Unknown application";
    }

    onSinkChanged: {
        if (!root.sink?.ready)
            return;
        const name = root.deviceName(root.sink);
        if (root.previousSinkName.length > 0 && root.previousSinkName !== name && Config.utilities.toasts.audioOutputChanged)
            Toaster.toast("Audio output changed", "Now using: " + name, "volume_up");
        root.previousSinkName = name;
    }

    onSourceChanged: {
        if (!root.source?.ready)
            return;
        const name = root.deviceName(root.source);
        if (root.previousSourceName.length > 0 && root.previousSourceName !== name && Config.utilities.toasts.audioInputChanged)
            Toaster.toast("Audio input changed", "Now using: " + name, "mic");
        root.previousSourceName = name;
    }

    Component.onCompleted: {
        root.previousSinkName = root.sink?.ready ? root.deviceName(root.sink) : "";
        root.previousSourceName = root.source?.ready ? root.deviceName(root.source) : "";
    }

    // PipeWire nodes are unbound by default; binding exposes volume/mute and
    // device metadata. Track every output, input and stream node.
    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks, ...root.sources, ...root.streams].filter(node => node)
    }

    IpcHandler {
        target: "audio"

        function cycleOutput(): void {
            root.cycleNextAudioOutput();
        }
    }
}
