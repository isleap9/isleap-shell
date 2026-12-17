pragma Singleton

import QtQuick
import Quickshell

// Resolves notification images and app icons from file paths, icon names or
// desktop entries. Shared by Notifs so the coordinator stays small.
Singleton {
    id: root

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
}
