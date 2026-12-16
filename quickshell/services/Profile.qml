pragma Singleton

import QtQuick
import Quickshell
import qs.config

// User profile details shown in the control center header and settings.
Singleton {
    id: root

    readonly property string avatarPath: String(Config.appearance.avatar ?? "").trim()
    readonly property string avatarUrl: avatarPath.length > 0 ? urlFor(avatarPath) : ""
    readonly property string avatarName: {
        if (avatarPath.length === 0)
            return "";
        const parts = avatarPath.split("/");
        return parts[parts.length - 1] || avatarPath;
    }

    function urlFor(path: string): string {
        return "file://" + encodeURI(path);
    }

    function toLocalPath(input): string {
        let value = String(input ?? "").trim();
        if (value.startsWith("file://")) {
            value = value.slice(7);
            try {
                value = decodeURIComponent(value);
            } catch (error) {
                // keep the raw path if it is not valid percent-encoding
            }
        }
        return value;
    }

    function setAvatar(input): void {
        const path = toLocalPath(input);
        if (path.length > 0)
            Config.appearance.avatar = path;
    }

    function clearAvatar(): void {
        Config.appearance.avatar = "";
    }
}
