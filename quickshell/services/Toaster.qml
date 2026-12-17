pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// In-shell status toasts (config loaded, charging, audio devices, VPN, ...).
// Distinct from desktop notifications handled by Notifs.
Singleton {
    id: root

    readonly property string info: "info"
    readonly property string success: "success"
    readonly property string warning: "warning"
    readonly property string error: "error"

    property list<var> toasts: []
    readonly property int count: root.toasts.length

    property bool _configNotified: false
    property bool _configErrorNotified: false
    property bool _dndSeeded: false
    property bool _lastDnd: false

    function toast(title, message, icon = "", type = "info", timeout = 5000): var {
        const ttl = timeout > 0 ? timeout : 5000;
        const entry = {
            title: String(title ?? ""),
            message: String(message ?? ""),
            icon: String(icon ?? ""),
            type: type || "info",
            timeout: ttl,
            closed: false,
            locks: 0,
            remaining: ttl,
            deadline: Date.now() + ttl
        };
        const owners = new Set();
        entry.close = function() {
            if (entry.closed)
                return;
            entry.closed = true;
            root.remove(entry);
        };
        entry.lock = function(owner) {
            owners.add(owner);
            entry.locks = owners.size;
            if (entry.locks > 0) {
                entry.remaining = Math.max(0, entry.deadline - Date.now());
                entry.deadline = 0;
            }
        };
        entry.unlock = function(owner) {
            owners.delete(owner);
            entry.locks = owners.size;
            if (entry.locks === 0 && !entry.closed)
                entry.deadline = Date.now() + Math.max(250, entry.remaining);
        };
        root.toasts = [entry, ...root.toasts];
        return entry;
    }

    function remove(entry): void {
        root.toasts = root.toasts.filter(item => item !== entry);
    }

    function clear(): void {
        const current = [...root.toasts];
        root.toasts = [];
        for (const entry of current)
            entry.closed = true;
    }

    function notifyConfigLoaded(): void {
        if (root._configNotified || !Config.loaded)
            return;
        root._configNotified = true;
        if (Config.loadError.length > 0) {
            root.notifyConfigError();
            return;
        }
        if (Config.utilities.toasts.configLoaded)
            root.toast("Config loaded", "Configuration loaded successfully", "settings", "success");
    }

    function notifyConfigError(): void {
        if (root._configErrorNotified || Config.loadError.length === 0)
            return;
        root._configErrorNotified = true;
        root.toast("Config load failed", Config.loadError, "error", "error");
    }

    function seedDnd(): void {
        root._lastDnd = Config.notifications.doNotDisturb;
        root._dndSeeded = true;
    }

    Component.onCompleted: {
        root.notifyConfigLoaded();
        root.notifyConfigError();
        root.seedDnd();
    }

    Connections {
        target: Config
        function onLoadedChanged(): void { root.notifyConfigLoaded(); }
        function onLoadErrorChanged(): void { root.notifyConfigError(); }
    }

    Connections {
        target: Config.notifications
        function onDoNotDisturbChanged(): void {
            const value = Config.notifications.doNotDisturb;
            if (!root._dndSeeded) {
                root.seedDnd();
                return;
            }
            if (value === root._lastDnd)
                return;
            root._lastDnd = value;
            if (!Config.utilities.toasts.dndChanged)
                return;
            if (value)
                root.toast("Do not disturb enabled", "Notifications are muted", "do_not_disturb_on", "info");
            else
                root.toast("Do not disturb disabled", "Notifications are shown", "do_not_disturb_off", "info");
        }
    }

    Timer {
        interval: 250
        repeat: true
        running: root.count > 0
        onTriggered: {
            const now = Date.now();
            let changed = false;
            const next = [];
            for (const entry of root.toasts) {
                if (!entry.closed && entry.deadline > 0 && now >= entry.deadline) {
                    entry.closed = true;
                    changed = true;
                } else if (!entry.closed) {
                    next.push(entry);
                }
            }
            if (changed)
                root.toasts = next;
        }
    }

    IpcHandler {
        target: "toaster"

        function info(title: string, message: string, icon: string): void {
            root.toast(title, message, icon, "info");
        }

        function success(title: string, message: string, icon: string): void {
            root.toast(title, message, icon, "success");
        }

        function warn(title: string, message: string, icon: string): void {
            root.toast(title, message, icon, "warning");
        }

        function error(title: string, message: string, icon: string): void {
            root.toast(title, message, icon, "error");
        }

        function count(): int {
            return root.count;
        }

        function clear(): void {
            root.clear();
        }
    }
}
