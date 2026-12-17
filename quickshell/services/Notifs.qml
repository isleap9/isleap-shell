pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config
import "NotifRules.js" as NotifRules
import "NotifStorage.js" as NotifStorage

// Desktop notification server and persistent notification history. Entries
// are newest-first in `entries`; `items` holds active entries and `toasts`
// holds oldest-first popup entries for the corner toast stack.
Singleton {
    id: root

    readonly property string statePath: Quickshell.env("HOME") + "/.local/state/isleap-shell/notifs.json"
    readonly property bool doNotDisturb: Config.notifications.doNotDisturb
    readonly property var tracked: server.trackedNotifications
    readonly property bool fullscreenActive: Hypr.focusedMonitor
        ? Hypr.hasFullscreenWindow(Hypr.focusedMonitor) : false

    property var entries: []
    property var items: []
    property var toasts: []
    property int count: 0

    property bool loaded: false
    property bool dirty: false

    NotificationServer {
        id: server

        bodySupported: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        inlineReplySupported: false
        keepOnReload: true

        onNotification: notification => root.createEntry(notification, true)
    }

    Component {
        id: entryComp
        NotifEntry {}
    }

    FileView {
        id: storage
        path: root.statePath
        blockLoading: true
        printErrors: false

        onLoaded: {
            root.restore(storage.text());
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.loaded = true;
            else
                root.loaded = true;
        }
    }

    Timer {
        id: saveTimer
        interval: 1000
        repeat: false
        onTriggered: {
            if (!root.loaded)
                return;
            storage.setText(NotifStorage.serializeEntries(root.entries));
            root.dirty = false;
        }
    }

    function makeEntry(props): var {
        const entry = entryComp.createObject(root, props);
        if (!entry)
            return null;
        entry.removalRequested.connect(function() {
            root.removeEntry(entry);
        });
        entry.closedChanged.connect(function() {
            root.sync();
            root.scheduleSave();
        });
        return entry;
    }

    function shouldShowPopup(): bool {
        return NotifRules.shouldShowPopup(root.doNotDisturb, Config.notifications.fullscreen, root.fullscreenActive);
    }

    function expireDelayMs(notification): real {
        return NotifRules.expireDelayMs({
            appTimeoutMs: notification ? notification.expireTimeout : -1,
            expire: Config.notifications.expire,
            fullscreenActive: root.fullscreenActive,
            timeoutMs: Config.notifications.timeoutMs,
            fullscreenExpireTimeout: Config.notifications.fullscreenExpireTimeout
        });
    }

    function popupAllowed(): bool {
        return !root.doNotDisturb
            && Drawers.current !== "sidebar"
            && NotifRules.shouldShowPopup(false, Config.notifications.fullscreen, root.fullscreenActive);
    }

    function createEntry(notification, live): var {
        if (live && notification)
            notification.tracked = true;
        const entry = root.makeEntry({
            notification: live ? notification : null,
            popup: live && root.popupAllowed(),
            closed: false,
            time: Date.now()
        });
        if (!entry)
            return null;
        root.entries = [entry, ...root.entries];
        root.sync();
        root.scheduleSave();
        return entry;
    }

    function restoreEntry(data): var {
        const actions = [];
        const source = Array.isArray(data.actions) ? data.actions : [];
        for (const item of source) {
            if (!item)
                continue;
            actions.push({
                identifier: String(item.identifier ?? ""),
                text: String(item.text ?? ""),
                invoke: function() {}
            });
        }
        return root.makeEntry({
            notification: null,
            popup: false,
            closed: false,
            id: String(data.id ?? ""),
            summary: String(data.summary ?? ""),
            body: String(data.body ?? ""),
            appIcon: String(data.appIcon ?? ""),
            appName: String(data.appName ?? ""),
            image: String(data.image ?? ""),
            desktopEntry: String(data.desktopEntry ?? ""),
            hints: ({}),
            expireTimeout: Number(data.expireTimeout ?? 0) || 0,
            urgency: Number(data.urgency ?? 1),
            resident: !!data.resident,
            hasActionIcons: !!data.hasActionIcons,
            actions: actions,
            time: Number(data.time) || Date.now()
        });
    }

    function restore(text): void {
        if (root.loaded)
            return;
        root.loaded = true;
        const restored = [];
        for (const data of NotifStorage.parsePersisted(text)) {
            const entry = root.restoreEntry(data);
            if (entry)
                restored.push(entry);
        }
        root.entries = [...root.entries, ...restored];
        root.sync();
    }

    function sync(): void {
        root.items = root.entries.filter(entry => entry && !entry.closed);
        root.toasts = [...root.entries].reverse().filter(entry => entry && entry.popup && !entry.closed);
        root.count = root.items.length;
    }

    function scheduleSave(): void {
        root.dirty = true;
        if (root.loaded)
            saveTimer.restart();
    }

    onLoadedChanged: {
        if (root.loaded && root.dirty)
            saveTimer.restart();
    }

    function removeEntry(entry): void {
        if (!entry || root.entries.indexOf(entry) === -1)
            return;
        root.entries = root.entries.filter(item => item !== entry);
        root.sync();
        root.scheduleSave();
    }

    function removeToast(entry): void {
        if (!entry || root.entries.indexOf(entry) === -1)
            return;
        entry.popup = false;
        root.sync();
    }

    function dismiss(entry): void {
        if (entry && typeof entry.dismiss === "function")
            entry.dismiss();
    }

    function expire(entry): void {
        if (entry && typeof entry.expire === "function")
            entry.expire();
    }

    function clearAll(): void {
        const current = root.entries.slice();
        for (const entry of current) {
            if (entry && typeof entry.close === "function")
                entry.close();
        }
    }

    function toggleDoNotDisturb(): void {
        Config.notifications.doNotDisturb = !Config.notifications.doNotDisturb;
    }

    function timeoutSeconds(entry): real {
        // The D-Bus Notify expire_timeout is in milliseconds (Quickshell
        // exposes the raw value).
        if (entry && entry.expireTimeout > 0)
            return Math.max(1, entry.expireTimeout / 1000);
        return Math.max(1, Config.notifications.timeoutMs / 1000);
    }

    function urlForPath(path): string {
        return NotifSources.urlForPath(path);
    }

    function iconSource(icon): string {
        return NotifSources.iconSource(icon);
    }

    function desktopEntryFor(notification): var {
        return NotifSources.desktopEntryFor(notification);
    }

    function appIconSource(notification): string {
        return NotifSources.appIconSource(notification);
    }

    function imageSource(notification): string {
        return NotifSources.imageSource(notification);
    }

    IpcHandler {
        target: "notifs"

        function count(): int {
            return root.count;
        }

        function list(): string {
            return root.items.map(entry => entry.summary || "").join("\n");
        }

        function clear(): void {
            root.clearAll();
        }

        function isDnd(): bool {
            return root.doNotDisturb;
        }

        function toggleDnd(): void {
            root.toggleDoNotDisturb();
        }
    }
}
