pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config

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

    NotificationServer {
        id: server

        bodySupported: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        inlineReplySupported: false
        keepOnReload: true

        onNotification: notification => root.handleNotification(notification)
    }

    function handleNotification(notification): void {
        notification.tracked = true;
        notification.closed.connect(function () {
            root.removeToast(notification);
        });
        if (!root.doNotDisturb)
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

    function timeoutSeconds(notification): real {
        if (notification && notification.expireTimeout > 0)
            return notification.expireTimeout;
        return Math.max(1, Config.notifications.timeoutMs / 1000);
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
