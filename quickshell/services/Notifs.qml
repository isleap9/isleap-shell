pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config
import "NotifRules.js" as NotifRules

// Desktop notification server + in-memory notification history.
// Tracked notifications stay in `items` until dismissed/expired by the app or
// cleared by the user; `toasts` only holds the notifications currently shown
// as top-right toasts.
Singleton {
    id: root

    property var toasts: []

    readonly property bool doNotDisturb: Config.notifications.doNotDisturb
    readonly property var tracked: server.trackedNotifications
    readonly property var items: server.trackedNotifications.values
    readonly property int count: items.length
    readonly property bool fullscreenActive: Hypr.focusedMonitor
        ? Hypr.hasFullscreenWindow(Hypr.focusedMonitor) : false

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

        onNotification: notification => root.handleNotification(notification)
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

    function handleNotification(notification): void {
        notification.tracked = true;
        notification.closed.connect(function () {
            root.removeToast(notification);
        });
        if (root.shouldShowPopup())
            root.addToast(notification);
    }

    function addToast(notification): void {
        const next = root.toasts.filter(item => item !== notification);
        next.push(notification);
        while (next.length > 5)
            next.shift();
        root.toasts = next;
    }

    function removeToast(notification): void {
        root.toasts = root.toasts.filter(item => item !== notification);
    }

    function dismiss(notification): void {
        if (notification)
            notification.dismiss();
    }

    function expire(notification): void {
        if (notification)
            notification.expire();
    }

    function clearAll(): void {
        const current = [...server.trackedNotifications.values];
        for (const notification of current)
            notification.dismiss();
    }

    function toggleDoNotDisturb(): void {
        Config.notifications.doNotDisturb = !Config.notifications.doNotDisturb;
    }

    function urlForPath(path): string {
        let value = String(path ?? "").trim();
        if (!value)
            return "";
        if (value.startsWith("~/"))
            value = String(Quickshell.env("HOME") || "") + value.slice(1);
        if (value.startsWith("file://") || value.startsWith("image://")
            || value.startsWith("qrc:") || value.startsWith("data:"))
            return value;
        if (value.startsWith("/"))
            return "file://" + encodeURI(value);
        return "";
    }

    function iconSource(icon): string {
        const value = String(icon ?? "").trim();
        if (!value)
            return "";
        const direct = root.urlForPath(value);
        if (direct)
            return direct;
        return Quickshell.iconPath(value, true);
    }

    function desktopEntryFor(notification): var {
        if (!notification)
            return null;
        const entries = DesktopEntries.applications.values;
        const count = entries.length;
        const desktopEntry = String(notification.desktopEntry ?? "").trim();
        const appName = String(notification.appName ?? "").trim();
        const candidates = [];
        const addCandidate = value => {
            const candidate = String(value ?? "").trim();
            if (!candidate || candidates.includes(candidate))
                return;
            candidates.push(candidate);
            if (candidate.toLowerCase().endsWith(".desktop"))
                candidates.push(candidate.slice(0, -8));
        };
        addCandidate(desktopEntry);
        addCandidate(appName);
        if (appName) {
            const lower = appName.toLowerCase();
            addCandidate(lower);
            addCandidate(lower.replace(/\s+/g, "-"));
            addCandidate(lower.replace(/\s+/g, ""));
        }
        for (const candidate of candidates) {
            const entry = DesktopEntries.heuristicLookup(candidate) || DesktopEntries.byId(candidate);
            if (entry)
                return entry;
        }
        if (count === 0)
            return null;
        const needle = appName.toLowerCase();
        if (!needle)
            return null;
        for (const entry of entries) {
            if (String(entry?.name ?? "").toLowerCase() === needle
                || String(entry?.startupClass ?? "").toLowerCase() === needle)
                return entry;
        }
        return null;
    }

    function appIconSource(notification): string {
        if (!notification)
            return "";
        const direct = root.iconSource(notification.appIcon);
        if (direct)
            return direct;
        const entry = root.desktopEntryFor(notification);
        if (!entry)
            return "";
        return root.iconSource(entry.icon);
    }

    function imageSource(notification): string {
        if (!notification)
            return "";
        let raw = String(notification.image ?? "").trim();
        if (!raw) {
            const hints = notification.hints || {};
            raw = String(hints["image-path"] ?? hints["image_path"] ?? "").trim();
        }
        if (!raw)
            return "";
        if (raw.startsWith("image://icon/")) {
            let rest = raw.slice("image://icon/".length);
            const query = rest.indexOf("?");
            if (query !== -1)
                rest = rest.slice(0, query);
            if (rest.startsWith("~/"))
                rest = String(Quickshell.env("HOME") || "") + rest.slice(1);
            // Quickshell encodes a plain image-path file path as
            // image://icon//abs/path, which the icon provider cannot load.
            if (rest.startsWith("/"))
                return "file://" + encodeURI(rest);
            return raw;
        }
        const direct = root.urlForPath(raw);
        if (direct)
            return direct;
        return Quickshell.iconPath(raw, true);
    }

    IpcHandler {
        target: "notifs"

        function count(): int {
            return root.count;
        }

        function list(): string {
            return root.items.map(notification => notification.summary || "").join("\n");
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
