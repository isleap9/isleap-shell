pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Shared state for the on-screen display. Volume (PipeWire) and brightness
// (brightnessctl poll) changes show the OSD for a short time.
Singleton {
    id: root

    property string kind: "volume"
    property real value: 0
    property bool muted: false
    property bool active: false

    property real progress: active ? 1 : 0

    property bool armed: false
    property real lastVolume: -1
    property bool lastMuted: false
    property int lastBrightness: -1

    // The control center and audio popup already show the volume slider, so an
    // OSD on top would duplicate feedback / cut through the drawer. Suppress
    // it while those drawers are open.
    readonly property bool blockedByDrawer: Drawers.current === "controlcenter" || Drawers.current === "audio"

    readonly property int percent: Math.round(Math.max(0, Math.min(1, value)) * 100)
    readonly property string label: {

        if (kind === "brightness")
            return "Brightness";
        return muted ? "Muted" : "Volume";
    }
    readonly property string icon: {
        if (kind === "brightness")
            return percent < 34 ? "brightness_low" : percent < 67 ? "brightness_medium" : "brightness_high";
        if (muted || percent === 0)
            return "volume_off";
        return percent < 50 ? "volume_down" : "volume_up";
    }

    Behavior on progress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }

    Timer {
        id: armTimer
        interval: 1500
        running: true
        onTriggered: {
            root.lastVolume = Audio.available ? Audio.volume : -1;
            root.lastMuted = Audio.muted;
            root.lastBrightness = Brightness.percent;
            root.armed = true;
        }
    }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: root.active = false
    }

    Connections {
        target: Drawers
        function onCurrentChanged() {
            if (root.blockedByDrawer)
                root.dismiss();
        }
    }

    Connections {
        target: Audio
        function onAvailableChanged() {
            if (Audio.available) {
                root.lastVolume = Audio.volume;
                root.lastMuted = Audio.muted;
            } else {
                root.lastVolume = -1;
            }
        }
        function onVolumeChanged() {
            root.maybeShowVolume();
        }
        function onMutedChanged() {
            root.maybeShowVolume();
        }
    }

    Connections {
        target: Brightness
        function onPercentChanged() {
            if (!root.armed || !Brightness.available)
                return;
            if (root.lastBrightness < 0) {
                root.lastBrightness = Brightness.percent;
                return;
            }
            if (root.lastBrightness === Brightness.percent)
                return;
            root.lastBrightness = Brightness.percent;
            root.showBrightness();
        }
    }

    function maybeShowVolume(): void {
        if (!root.armed || !Audio.available)
            return;
        if (root.lastVolume < 0) {
            root.lastVolume = Audio.volume;
            root.lastMuted = Audio.muted;
            return;
        }
        if (Math.abs(Audio.volume - root.lastVolume) < 0.0005 && Audio.muted === root.lastMuted)
            return;
        root.lastVolume = Audio.volume;
        root.lastMuted = Audio.muted;
        root.showVolume();
    }

    function showVolume(): void {
        if (root.blockedByDrawer)
            return;
        kind = "volume";
        value = Audio.volume;
        muted = Audio.muted;
        active = true;
        hideTimer.restart();
    }

    function showBrightness(): void {
        if (root.blockedByDrawer)
            return;
        kind = "brightness";
        value = Brightness.percent / 100;
        muted = false;
        active = true;
        hideTimer.restart();
    }

    function dismiss(): void {
        active = false;
        hideTimer.stop();
    }
}
