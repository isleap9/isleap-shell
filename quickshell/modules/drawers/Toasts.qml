pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.services
import qs.components

// Notification popup stack attached to one of the four frame corners,
// chosen by Config.notifications.position. The stack is a single
// surface-colored panel that grows and shrinks smoothly with its cards; the
// cards themselves follow the Caelestia notification style (dynamic height,
// glass-like rounded containers, slide-in/out and swipe dismissal).
Item {
    id: root

    anchors.fill: parent

    property real cutoutLeft: 0
    property real cutoutTop: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property bool screenFocused: true

    readonly property real panelWidth: 430
    readonly property real panelPadding: Appearance.spacing.lg
    readonly property real edgePadding: 6
    readonly property real flareSize: Appearance.radii.flare
    readonly property int toastCount: Notifs.toasts.length
    readonly property bool showing: screenFocused && toastCount > 0

    readonly property string position: Config.notifications.position || "top-right"
    readonly property bool alignRight: position.indexOf("right") !== -1
    readonly property bool alignTop: position.indexOf("top") !== -1

    readonly property real availableWidth: Math.max(0, cutoutRight - cutoutLeft)
    readonly property real drawerWidth: Math.min(panelWidth, availableWidth)
    readonly property real contentWidth: Math.max(0, drawerWidth - panelPadding - edgePadding)
    readonly property real cutoutHeight: Math.max(0, cutoutBottom - cutoutTop)
    readonly property real targetHeight: list.contentHeight > 0.01
        ? list.contentHeight + panelPadding + edgePadding
        : 0

    // Animated panel height driven by the ListView content height.
    property real drawerHeight: targetHeight
    property real openProgress: toastCount > 0 ? 1 : 0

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
        Math.min(Appearance.radii.cardLarge, drawerHeight, drawerWidth / 2)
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
        return Math.max(cutoutTop, cutoutBottom - targetHeight - flareSize);
    }
    readonly property real maskWidth: showing
        ? Math.min(drawerWidth + flareSize, Math.max(0, cutoutRight - maskX))
        : 0
    readonly property real maskHeight: showing
        ? Math.min(targetHeight + flareSize, Math.max(0, cutoutBottom - maskY))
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

    // ---- Shared panel surface -----------------------------------------------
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
                CAnim {}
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

    // ---- Cards ---------------------------------------------------------------
    Item {
        id: contentClip

        visible: root.drawerHeight > 0.01 && root.drawerWidth > 0.01
        x: root.drawerX
        y: root.drawerY
        width: root.drawerWidth
        height: root.drawerHeight
        clip: true

        ListView {
            id: list

            anchors.top: root.alignTop ? parent.top : undefined
            anchors.bottom: root.alignTop ? undefined : parent.bottom
            anchors.left: parent.left
            anchors.topMargin: root.edgePadding
            anchors.bottomMargin: root.edgePadding
            anchors.leftMargin: root.alignRight ? root.panelPadding : root.edgePadding
            width: root.contentWidth
            height: Math.max(1, root.cutoutHeight - root.panelPadding - root.edgePadding)

            orientation: Qt.Vertical
            verticalLayoutDirection: root.alignTop ? ListView.TopToBottom : ListView.BottomToTop
            interactive: false
            clip: false
            spacing: Appearance.spacing.md
            cacheBuffer: 2000

            model: ScriptModel {
                values: [...Notifs.toasts].reverse()
            }

            delegate: ToastCard {
                required property var modelData
                required property int index

                width: list.width
                notification: modelData
                edgeSign: root.alignRight ? 1 : -1
            }

            move: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Appearance.anim.emphasized
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.emphasizedCurve
                }
            }

            displaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Appearance.anim.emphasized
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.emphasizedCurve
                }
            }
        }
    }
}
