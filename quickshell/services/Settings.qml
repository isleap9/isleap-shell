pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Visibility and selected page state for the floating settings window,
// shared between the control center, shell.qml and the IPC handler.
Singleton {
    id: root

    property bool opened: false
    property string page: "appearance"

    function show(): void {
        root.opened = true;
    }

    function hide(): void {
        root.opened = false;
    }

    function toggle(): void {
        root.opened = !root.opened;
    }

    IpcHandler {
        target: "settings"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }

        function showPage(pageId: string): void {
            if (pageId.length > 0)
                root.page = pageId;
            root.show();
        }

        function isOpen(): bool {
            return root.opened;
        }
    }
}
