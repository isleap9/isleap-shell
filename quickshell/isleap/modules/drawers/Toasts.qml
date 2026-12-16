pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

// Notification toast stack attached to one of the four frame corners,
// chosen by Config.notifications.position.
Item {
    id: root

    anchors.fill: parent

    property real cutoutLeft: 0
    property real cutoutTop: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property bool screenFocused: true

    readonly property real toastWidth: 380
    readonly property real toastHeight: 140
    readonly property real gap: 8
    readonly property real flareSize: Appearance.radii.flare
    readonly property int toastCount: Notifs.toasts.length
    readonly property bool showing: screenFocused && toastCount > 0

    readonly property string position: Config.notifications.position || "top-right"
    readonly property bool alignRight: position.indexOf("right") !== -1
    readonly property bool alignTop: position.indexOf("top") !== -1
    readonly property real stackHeight: toastCount > 0
        ? toastCount * (toastHeight + gap) - gap
        : 0

    visible: screenFocused
    enabled: showing

    // Region of the toast stack included in the frame input mask.
    readonly property real maskX: {
        if (!showing)
            return 0;
        if (alignRight)
            return Math.max(cutoutLeft, cutoutRight - toastWidth - flareSize);
        return cutoutLeft;
    }
    readonly property real maskY: {
        if (!showing)
            return 0;
        if (alignTop)
            return cutoutTop;
        return Math.max(cutoutTop, cutoutBottom - stackHeight - flareSize);
    }
    readonly property real maskWidth: showing
        ? Math.min(toastWidth + flareSize, Math.max(0, cutoutRight - maskX))
        : 0
    readonly property real maskHeight: showing
        ? Math.min(stackHeight + flareSize, Math.max(0, cutoutBottom - maskY))
        : 0

    Repeater {
        model: ScriptModel {
            values: Notifs.toasts
        }

        delegate: ToastCard {
            required property var modelData
            required property int index

            notification: modelData
            stackPos: Notifs.toasts.length - 1 - index
            alignRight: root.alignRight
            alignTop: root.alignTop
            cutoutLeft: root.cutoutLeft
            cutoutTop: root.cutoutTop
            cutoutRight: root.cutoutRight
            cutoutBottom: root.cutoutBottom
        }
    }
}
