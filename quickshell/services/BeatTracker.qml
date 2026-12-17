pragma Singleton

import QtQuick
import Quickshell
import "BeatEstimate.js" as BeatEstimate

// Pure-QML BPM estimate fed by Cava while the main dashboard tab with a media
// GIF is open. Owns its own Cava lease so the GIF can react on that tab.
Singleton {
    id: root

    property bool active: false
    property real bpm: 120
    property var _state: BeatEstimate.initialState()

    onActiveChanged: {
        if (root.active) {
            root._state = BeatEstimate.initialState();
            root.bpm = root._state.bpm;
            Audio.cava.acquire("dashboard-beat");
        } else {
            Audio.cava.release("dashboard-beat");
            root._state = BeatEstimate.initialState();
            root.bpm = root._state.bpm;
        }
    }

    Component.onDestruction: Audio.cava.release("dashboard-beat")

    Connections {
        target: Audio.cava
        function onValuesChanged(): void {
            if (!root.active)
                return;
            root._state = BeatEstimate.update(root._state, Audio.cava.values, Date.now());
            root.bpm = root._state.bpm;
        }
    }
}
