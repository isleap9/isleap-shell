pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// Shared state for the on-screen display: live volume, microphone and
// brightness values plus show/hide/hover timing. Suppressed whenever any
// drawer is open so the small edge OSD never overlaps drawer content.
Singleton {
    id: root

    property bool active: false
    property bool hovered: false

    property real volume: 0
    property bool muted: false
    property real sourceVolume: 0
    property bool sourceMuted: false
    property real brightness: 0

    readonly property string focusedScreenName: {
        const monitor = Hyprland.focusedMonitor;
        return monitor && monitor.name ? String(monitor.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(root.focusedScreenName)
    readonly property bool osdEnabledHere: root.screenCfg.osd.enabled
    readonly property bool showVolume: true
    readonly property bool showSource: !!root.screenCfg.osd.enableMicrophone && !!Audio.sourceAvailable
    readonly property bool showBrightness: !!root.screenCfg.osd.enableBrightness && !!Brightness.available
    readonly property int visibleRowCount: (root.showVolume ? 1 : 0)
        + (root.showSource ? 1 : 0)
        + (root.showBrightness ? 1 : 0)
    onOsdEnabledHereChanged: { if (!root.osdEnabledHere) root.dismiss(); }

    property real progress: active ? 1 : 0

    readonly property bool blockedByDrawer: Drawers.current !== ""

    property bool armed: false
    property real lastVolume: -1
    property bool lastMuted: false
    property real lastSourceVolume: -1
    property bool lastSourceMuted: false
    property int lastBrightness: -1

    Behavior on progress {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }

    function snapshot(): void {
        root.volume = Audio.volume;
        root.muted = Audio.muted;
        root.sourceVolume = Audio.sourceVolume;
        root.sourceMuted = Audio.sourceMuted;
        root.brightness = Brightness.percent / 100;
    }

    function seed(): void {
        root.lastVolume = Audio.available ? Audio.volume : -1;
        root.lastMuted = Audio.muted;
        root.lastSourceVolume = Audio.sourceAvailable ? Audio.sourceVolume : -1;
        root.lastSourceMuted = Audio.sourceMuted;
        root.lastBrightness = Brightness.available ? Brightness.percent : -1;
    }

    function show(): void {
        if (!root.screenCfg.osd.enabled || root.blockedByDrawer)
            return;
        root.snapshot();
        root.active = true;
        if (!root.hovered)
            hideTimer.restart();
    }

    function dismiss(): void {
        root.active = false;
        root.hovered = false;
        hideTimer.stop();
    }

    function setHovered(value: bool): void {
        const next = !!value;
        if (root.hovered === next)
            return;
        if (next && (!root.screenCfg.osd.enabled || root.blockedByDrawer))
            return;
        root.hovered = next;
        if (next) {
            if (!root.active)
                root.snapshot();
            root.active = true;
            hideTimer.stop();
        } else if (root.active) {
            hideTimer.restart();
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
        root.show();
    }

    function maybeShowSource(): void {
        if (!root.armed || !root.screenCfg.osd.enableMicrophone || !Audio.sourceAvailable)
            return;
        if (root.lastSourceVolume < 0) {
            root.lastSourceVolume = Audio.sourceVolume;
            root.lastSourceMuted = Audio.sourceMuted;
            return;
        }
        if (Math.abs(Audio.sourceVolume - root.lastSourceVolume) < 0.0005 && Audio.sourceMuted === root.lastSourceMuted)
            return;
        root.lastSourceVolume = Audio.sourceVolume;
        root.lastSourceMuted = Audio.sourceMuted;
        root.show();
    }

    Connections {
        target: Drawers
        function onCurrentChanged(): void {
            if (root.blockedByDrawer)
                root.dismiss();
        }
    }

    Connections {
        target: Audio
        function onAvailableChanged(): void {
            if (Audio.available) {
                root.lastVolume = Audio.volume;
                root.lastMuted = Audio.muted;
            } else {
                root.lastVolume = -1;
            }
        }
        function onVolumeChanged(): void { root.maybeShowVolume(); }
        function onMutedChanged(): void { root.maybeShowVolume(); }
        function onSourceAvailableChanged(): void {
            if (Audio.sourceAvailable) {
                root.lastSourceVolume = Audio.sourceVolume;
                root.lastSourceMuted = Audio.sourceMuted;
            } else {
                root.lastSourceVolume = -1;
            }
        }
        function onSourceVolumeChanged(): void { root.maybeShowSource(); }
        function onSourceMutedChanged(): void { root.maybeShowSource(); }
    }

    Connections {
        target: Brightness
        function onAvailableChanged(): void {
            if (Brightness.available) {
                root.lastBrightness = Brightness.percent;
            } else {
                root.lastBrightness = -1;
            }
        }
        function onPercentChanged(): void {
            if (!root.armed || !Brightness.available || !root.screenCfg.osd.enableBrightness)
                return;
            if (root.lastBrightness < 0) {
                root.lastBrightness = Brightness.percent;
                return;
            }
            if (root.lastBrightness === Brightness.percent)
                return;
            root.lastBrightness = Brightness.percent;
            root.show();
        }
    }

    Timer {
        id: armTimer
        interval: 1500
        running: true
        onTriggered: {
            root.seed();
            root.armed = true;
        }
    }

    Timer {
        id: hideTimer
        interval: Math.max(100, root.screenCfg.osd.hideDelay || 2000)
        repeat: false
        onTriggered: {
            if (!root.hovered)
                root.active = false;
        }
    }
}
