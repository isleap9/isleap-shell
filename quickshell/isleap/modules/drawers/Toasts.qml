pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

// Top-right notification toast stack, attached to the top/right frame.
Item {
    id: root

    anchors.fill: parent

    property real cutoutTop: 0
    property real cutoutRight: 0
    property bool screenFocused: true

    readonly property real toastWidth: 380
    readonly property real toastHeight: 140
    readonly property real gap: 8
    readonly property real flareSize: Appearance.radii.flare
    readonly property int toastCount: Notifs.toasts.length
    readonly property bool showing: screenFocused && toastCount > 0

    visible: screenFocused
    enabled: showing

    // Region of the toast stack included in the frame input mask.
    readonly property real maskX: showing ? Math.max(0, cutoutRight - toastWidth - flareSize) : 0
    readonly property real maskY: showing ? cutoutTop : 0
    readonly property real maskWidth: showing ? Math.min(toastWidth + flareSize, cutoutRight - maskX) : 0
    readonly property real maskHeight: showing
        ? toastCount * (toastHeight + gap) - gap + flareSize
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
            cutoutTop: root.cutoutTop
            cutoutRight: root.cutoutRight
        }
    }
}
