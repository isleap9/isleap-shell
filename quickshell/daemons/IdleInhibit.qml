pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Manual "keep awake" toggle backed by the Wayland idle-inhibit protocol.
Singleton {
    id: root

    property bool inhibitIdle: false
    readonly property bool active: root.inhibitIdle
    property double inhibitingSince: 0

    onInhibitIdleChanged: {
        root.inhibitingSince = root.inhibitIdle ? Date.now() : 0;
    }

    function toggle(): void {
        root.inhibitIdle = !root.inhibitIdle;
    }

    IdleInhibitor {
        enabled: root.inhibitIdle
        window: PanelWindow {
            implicitWidth: 0
            implicitHeight: 0
            color: "transparent"
            mask: Region {}
        }
    }

    IpcHandler {
        target: "idleInhibitor"

        function isEnabled(): bool {
            return root.inhibitIdle;
        }

        function toggle(): void {
            root.toggle();
        }

        function enable(): void {
            root.inhibitIdle = true;
        }

        function disable(): void {
            root.inhibitIdle = false;
        }
    }
}
