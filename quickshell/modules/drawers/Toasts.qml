pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.services

// Notification toast stack attached to one of the four frame corners,
// chosen by Config.notifications.position. The whole stack shares a single
// surface-colored drawer that grows out of the frame as toasts are added or
// removed; individual toasts are container cards living inside it.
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

    readonly property real availableWidth: Math.max(0, cutoutRight - cutoutLeft)
    readonly property real drawerWidth: Math.min(toastWidth, availableWidth)
    readonly property real stackHeight: toastCount > 0
        ? toastCount * (toastHeight + gap) - gap
        : 0

    // Animated drawer size: grows/shrinks along the axis perpendicular to the
    // attached frame edge as notifications are added or removed.
    property real drawerHeight: stackHeight
    property real openProgress: stackHeight > 0 ? 1 : 0

    Behavior on drawerHeight {
        NumberAnimation {
            duration: Appearance.anim.emphasized
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.emphasizedCurve
        }
    }

    Behavior on openProgress {
        NumberAnimation {
            duration: Appearance.anim.emphasized
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.emphasizedCurve
        }
    }

    readonly property real drawerX: alignRight ? cutoutRight - drawerWidth : cutoutLeft
    readonly property real drawerRight: drawerX + drawerWidth
    readonly property real drawerY: alignTop ? cutoutTop : cutoutBottom - drawerHeight
    readonly property real drawerBottom: alignTop ? cutoutTop + drawerHeight : cutoutBottom
    readonly property real cornerRadius: Math.max(
        0,
        Math.min(Appearance.radii.drawer, drawerHeight, drawerWidth / 2)
    )

    visible: screenFocused
    enabled: showing

    // Region of the toast stack included in the frame input mask.
    readonly property real maskX: {
        if (!showing)
            return 0;
        if (alignRight)
            return Math.max(cutoutLeft, cutoutRight - drawerWidth - flareSize);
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
        ? Math.min(drawerWidth + flareSize, Math.max(0, cutoutRight - maskX))
        : 0
    readonly property real maskHeight: showing
        ? Math.min(stackHeight + flareSize, Math.max(0, cutoutBottom - maskY))
        : 0

    function px(v: real): string {
        return Number(v).toFixed(2);
    }

    readonly property string shapePath: {
        const x0 = root.drawerX;
        const x1 = root.drawerRight;
        const top = root.drawerY;
        const bottom = root.drawerBottom;
        const r = root.cornerRadius;
        const P = root.px;
        if (root.alignRight && root.alignTop) {
            return `M ${P(x0)} ${P(root.cutoutTop)} L ${P(x1)} ${P(root.cutoutTop)} L ${P(x1)} ${P(bottom)} L ${P(x0 + r)} ${P(bottom)} A ${P(r)} ${P(r)} 0 0 1 ${P(x0)} ${P(bottom - r)} L ${P(x0)} ${P(root.cutoutTop)} Z`;
        }
        if (!root.alignRight && root.alignTop) {
            return `M ${P(root.cutoutLeft)} ${P(root.cutoutTop)} L ${P(x1)} ${P(root.cutoutTop)} L ${P(x1)} ${P(bottom - r)} A ${P(r)} ${P(r)} 0 0 1 ${P(x1 - r)} ${P(bottom)} L ${P(root.cutoutLeft)} ${P(bottom)} Z`;
        }
        if (root.alignRight && !root.alignTop) {
            return `M ${P(x0 + r)} ${P(top)} L ${P(x1)} ${P(top)} L ${P(x1)} ${P(root.cutoutBottom)} L ${P(x0)} ${P(root.cutoutBottom)} L ${P(x0)} ${P(top + r)} A ${P(r)} ${P(r)} 0 0 1 ${P(x0 + r)} ${P(top)} Z`;
        }
        return `M ${P(root.cutoutLeft)} ${P(top)} L ${P(x1 - r)} ${P(top)} A ${P(r)} ${P(r)} 0 0 1 ${P(x1)} ${P(top + r)} L ${P(x1)} ${P(root.cutoutBottom)} L ${P(root.cutoutLeft)} ${P(root.cutoutBottom)} Z`;
    }

    readonly property var flares: {
        const R = root.flareSize;
        if (root.alignRight && root.alignTop) {
            return [
                { corner: "topRight", x: root.drawerX - R + 1, y: root.cutoutTop - 1 },
                { corner: "topRight", x: root.cutoutRight - R + 1, y: root.drawerBottom - 1 }
            ];
        }
        if (!root.alignRight && root.alignTop) {
            return [
                { corner: "topLeft", x: root.drawerRight - 1, y: root.cutoutTop - 1 },
                { corner: "topLeft", x: root.cutoutLeft - 1, y: root.drawerBottom - 1 }
            ];
        }
        if (root.alignRight && !root.alignTop) {
            return [
                { corner: "bottomRight", x: root.drawerX - R + 1, y: root.cutoutBottom - R + 1 },
                { corner: "bottomRight", x: root.cutoutRight - R + 1, y: root.drawerY - R + 1 }
            ];
        }
        return [
            { corner: "bottomLeft", x: root.drawerRight - 1, y: root.cutoutBottom - R + 1 },
            { corner: "bottomLeft", x: root.cutoutLeft - 1, y: root.drawerY - R + 1 }
        ];
    }
    readonly property var flareA: root.flares[0]
    readonly property var flareB: root.flares[1]

    // ---- Shared drawer surface ----------------------------------------------
    Shape {
        anchors.fill: parent
        visible: root.drawerHeight > 0.01 && root.drawerWidth > 0.01

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0

            PathSvg {
                path: root.shapePath
            }

            Behavior on fillColor {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }
    }

    // ---- Flares at the frame junctions --------------------------------------
    Flare {
        visible: root.drawerHeight > 0.01 && root.openProgress > 0.001
        fillCorner: root.flareA.corner
        x: root.flareA.x
        y: root.flareA.y
        scale: root.openProgress
    }

    Flare {
        visible: root.drawerHeight > 0.01 && root.openProgress > 0.001
        fillCorner: root.flareB.corner
        x: root.flareB.x
        y: root.flareB.y
        scale: root.openProgress
    }

    // ---- Toast cards --------------------------------------------------------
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
            drawerWidth: root.drawerWidth
        }
    }
}
