import QtQuick
import "NotifGrouping.js" as NotifGrouping

// One notification in history, either wrapping a live Quickshell Notification
// or restored from notifs.json. UI rows lock an entry while mounted so close
// animations can finish before the coordinator removes it.
QtObject {
    id: root

    property var notification: null
    property string id: ""
    property string summary: ""
    property string body: ""
    property string appIcon: ""
    property string appName: ""
    property string image: ""
    property string desktopEntry: ""
    property var hints: ({})
    property real expireTimeout: 0
    property int urgency: 1
    property bool resident: false
    property bool hasActionIcons: false
    property var actions: []
    property real time: Date.now()
    property int ageMins: 0
    readonly property string timeStr: NotifGrouping.formatAge(root.ageMins)
    property bool popup: false
    property bool closed: false
    property var locks: []

    property bool _finished: false
    property bool _liveClosed: false

    signal removalRequested()

    onNotificationChanged: {
        if (root.notification) {
            root._liveClosed = false;
            root.copyFromLive();
        }
    }

    function copyActions(): var {
        const live = root.notification;
        const out = [];
        if (!live)
            return out;
        let source = [];
        try {
            source = Array.from(live.actions ?? []);
        } catch (error) {
            source = [];
        }
        for (const action of source) {
            if (!action)
                continue;
            const identifier = String(action.identifier ?? "");
            const text = String(action.text ?? "");
            let invoke = function() {};
            if (typeof action.invoke === "function") {
                invoke = function() {
                    try {
                        action.invoke();
                    } catch (error) {
                    }
                };
            }
            out.push({ identifier: identifier, text: text, invoke: invoke });
        }
        return out;
    }

    function copyFromLive(): void {
        const live = root.notification;
        if (!live)
            return;
        try {
            root.id = String(live.id ?? "");
            root.summary = String(live.summary ?? "");
            root.body = String(live.body ?? "");
            root.appIcon = String(live.appIcon ?? "");
            root.appName = String(live.appName ?? "");
            root.image = String(live.image ?? "");
            root.desktopEntry = String(live.desktopEntry ?? "");
            root.expireTimeout = Number(live.expireTimeout ?? 0) || 0;
            const value = Number(live.urgency);
            root.urgency = Number.isFinite(value) ? Math.round(value) : 1;
            root.resident = !!live.resident;
            root.hasActionIcons = !!live.hasActionIcons;
            const hints = live.hints;
            root.hints = (hints && typeof hints === "object") ? hints : ({});
            root.actions = root.copyActions();
        } catch (error) {
        }
    }

    function updateAge(): void {
        const time = Number(root.time);
        if (!Number.isFinite(time)) {
            root.ageMins = 0;
            return;
        }
        root.ageMins = Math.max(0, Math.floor((Date.now() - root.time) / 60000));
    }

    function lock(owner): void {
        if (!owner)
            return;
        if (root.locks.indexOf(owner) !== -1)
            return;
        const next = [...root.locks];
        next.push(owner);
        root.locks = next;
    }

    function unlock(owner): void {
        const index = root.locks.indexOf(owner);
        if (index === -1)
            return;
        const next = root.locks.slice();
        next.splice(index, 1);
        root.locks = next;
        if (next.length === 0 && root.closed)
            root.finish();
    }

    function close(): void {
        if (root.closed)
            return;
        root.closed = true;
        if (root.locks.length === 0)
            root.finish();
    }

    function finish(): void {
        if (root._finished)
            return;
        root._finished = true;
        const live = root.notification;
        if (live && !root._liveClosed && typeof live.dismiss === "function") {
            try {
                live.dismiss();
            } catch (error) {
            }
        }
        root.removalRequested();
    }

    function dismiss(): void {
        const live = root.notification;
        if (live && typeof live.dismiss === "function") {
            try {
                live.dismiss();
                return;
            } catch (error) {
            }
        }
        root.close();
    }

    function expire(): void {
        const live = root.notification;
        if (live && typeof live.expire === "function") {
            try {
                live.expire();
                return;
            } catch (error) {
            }
        }
        root.close();
    }

    function invokeAction(action): void {
        if (action && typeof action.invoke === "function") {
            try {
                action.invoke();
            } catch (error) {
            }
        }
        if (!root.resident)
            root.close();
    }

    Component.onCompleted: {
        root.updateAge();
        if (root.notification)
            root.copyFromLive();
    }

    property Timer ageTimer: Timer {
        interval: 30000
        repeat: true
        running: !root.closed
        onTriggered: root.updateAge()
    }

    property Connections liveConnections: Connections {
        target: root.notification
        enabled: root.notification !== null

        function onSummaryChanged() { root.copyFromLive(); }
        function onBodyChanged() { root.copyFromLive(); }
        function onAppIconChanged() { root.copyFromLive(); }
        function onAppNameChanged() { root.copyFromLive(); }
        function onImageChanged() { root.copyFromLive(); }
        function onDesktopEntryChanged() { root.copyFromLive(); }
        function onHintsChanged() { root.copyFromLive(); }
        function onExpireTimeoutChanged() { root.copyFromLive(); }
        function onUrgencyChanged() { root.copyFromLive(); }
        function onResidentChanged() { root.copyFromLive(); }
        function onHasActionIconsChanged() { root.copyFromLive(); }
        function onActionsChanged() { root.copyFromLive(); }
        function onClosed() {
            root._liveClosed = true;
            root.close();
        }
    }
}
