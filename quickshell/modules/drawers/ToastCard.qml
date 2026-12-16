pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// One notification toast attached to the configured frame corner. The
// surface-colored background extends into the adjacent frame edges and uses
// Flare fillets at every frame junction.
Item {
    id: root

    anchors.fill: parent

    required property var notification
    property int stackPos: 0
    property bool alignRight: true
    property bool alignTop: true
    property real cutoutLeft: 0
    property real cutoutTop: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0

    readonly property real toastWidth: 380
    readonly property real toastHeight: 140
    readonly property real gap: 8
    readonly property bool attached: stackPos === 0

    property real reveal: 0
    property real dismissProgress: 0
    property bool closing: false
    property bool pendingDismiss: false

    readonly property real slotTop: alignTop
        ? cutoutTop + stackPos * (toastHeight + gap)
        : cutoutBottom - toastHeight - stackPos * (toastHeight + gap)
    readonly property real areaHeight: toastHeight * reveal
    readonly property real y0: alignTop ? slotTop : slotTop + toastHeight - areaHeight
    readonly property real y1: alignTop ? slotTop + areaHeight : slotTop + toastHeight
    readonly property real toastX: alignRight ? cutoutRight - toastWidth : cutoutLeft
    readonly property real toastRight: toastX + toastWidth
    readonly property real cornerRadius: Math.max(0, Math.min(Appearance.radii.cardLarge, areaHeight, toastWidth / 2))

    NumberAnimation {
        id: openAnim
        target: root
        property: "reveal"
        from: 0
        to: 1
        duration: Appearance.anim.emphasized
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.emphasizedCurve
    }

    NumberAnimation {
        id: closeAnim
        target: root
        property: "reveal"
        to: 0
        duration: Appearance.anim.emphasized
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.emphasizedCurve
        onFinished: root.finishClose()
    }

    NumberAnimation {
        id: timeoutAnim
        target: root
        property: "dismissProgress"
        from: 0
        to: 1
        onFinished: root.requestClose(false)
    }

    Component.onCompleted: {
        openAnim.start();
        timeoutAnim.duration = Math.max(1000, Notifs.timeoutSeconds(root.notification) * 1000);
        timeoutAnim.start();
    }

    function requestClose(dismissNotification: bool): void {
        if (closing)
            return;
        closing = true;
        pendingDismiss = dismissNotification;
        openAnim.stop();
        timeoutAnim.stop();
        closeAnim.restart();
    }

    function finishClose(): void {
        if (pendingDismiss && root.notification)
            root.notification.dismiss();
        Notifs.removeToast(root.notification);
    }

    function px(v: real): string {
        return Number(v).toFixed(2);
    }

    function buildPath(): string {
        const x0 = root.toastX;
        const x1 = root.toastRight;
        const top = root.y0;
        const bottom = root.y1;
        const r = root.cornerRadius;
        const left = root.cutoutLeft;
        const frameTop = root.cutoutTop;
        const right = root.cutoutRight;
        const frameBottom = root.cutoutBottom;
        const P = root.px;

        if (root.attached) {
            if (root.alignRight && root.alignTop) {
                return `M ${P(x0)} ${P(frameTop)} L ${P(right)} ${P(frameTop)} L ${P(right)} ${P(bottom)} L ${P(x0 + r)} ${P(bottom)} A ${P(r)} ${P(r)} 0 0 1 ${P(x0)} ${P(bottom - r)} L ${P(x0)} ${P(frameTop)} Z`;
            }
            if (!root.alignRight && root.alignTop) {
                return `M ${P(left)} ${P(frameTop)} L ${P(x1)} ${P(frameTop)} L ${P(x1)} ${P(bottom - r)} A ${P(r)} ${P(r)} 0 0 1 ${P(x1 - r)} ${P(bottom)} L ${P(left)} ${P(bottom)} Z`;
            }
            if (root.alignRight && !root.alignTop) {
                return `M ${P(x0 + r)} ${P(top)} L ${P(right)} ${P(top)} L ${P(right)} ${P(frameBottom)} L ${P(x0)} ${P(frameBottom)} L ${P(x0)} ${P(top + r)} A ${P(r)} ${P(r)} 0 0 1 ${P(x0 + r)} ${P(top)} Z`;
            }
            return `M ${P(left)} ${P(top)} L ${P(x1 - r)} ${P(top)} A ${P(r)} ${P(r)} 0 0 1 ${P(x1)} ${P(top + r)} L ${P(x1)} ${P(frameBottom)} L ${P(left)} ${P(frameBottom)} Z`;
        }

        if (root.alignRight) {
            return `M ${P(x0 + r)} ${P(top)} L ${P(right)} ${P(top)} L ${P(right)} ${P(bottom)} L ${P(x0 + r)} ${P(bottom)} A ${P(r)} ${P(r)} 0 0 1 ${P(x0)} ${P(bottom - r)} L ${P(x0)} ${P(top + r)} A ${P(r)} ${P(r)} 0 0 1 ${P(x0 + r)} ${P(top)} Z`;
        }
        return `M ${P(left)} ${P(top)} L ${P(x1 - r)} ${P(top)} A ${P(r)} ${P(r)} 0 0 1 ${P(x1)} ${P(top + r)} L ${P(x1)} ${P(bottom - r)} A ${P(r)} ${P(r)} 0 0 1 ${P(x1 - r)} ${P(bottom)} L ${P(left)} ${P(bottom)} Z`;
    }

    function buildFlares(): var {
        const R = Appearance.radii.flare;
        if (root.attached) {
            if (root.alignRight && root.alignTop) {
                return [
                    { corner: "topRight", x: root.toastX - R + 1, y: root.cutoutTop - 1 },
                    { corner: "topRight", x: root.cutoutRight - R + 1, y: root.y1 - 1 }
                ];
            }
            if (!root.alignRight && root.alignTop) {
                return [
                    { corner: "topLeft", x: root.toastRight - 1, y: root.cutoutTop - 1 },
                    { corner: "topLeft", x: root.cutoutLeft - 1, y: root.y1 - 1 }
                ];
            }
            if (root.alignRight && !root.alignTop) {
                return [
                    { corner: "bottomRight", x: root.toastX - R + 1, y: root.cutoutBottom - R + 1 },
                    { corner: "bottomRight", x: root.cutoutRight - R + 1, y: root.y0 - R + 1 }
                ];
            }
            return [
                { corner: "bottomLeft", x: root.toastRight - 1, y: root.cutoutBottom - R + 1 },
                { corner: "bottomLeft", x: root.cutoutLeft - 1, y: root.y0 - R + 1 }
            ];
        }
        if (root.alignRight) {
            return [
                { corner: "bottomRight", x: root.cutoutRight - R + 1, y: root.y0 - R + 1 },
                { corner: "topRight", x: root.cutoutRight - R + 1, y: root.y1 - 1 }
            ];
        }
        return [
            { corner: "bottomLeft", x: root.cutoutLeft - 1, y: root.y0 - R + 1 },
            { corner: "topLeft", x: root.cutoutLeft - 1, y: root.y1 - 1 }
        ];
    }

    readonly property string shapePath: root.buildPath()
    readonly property var flares: root.buildFlares()
    readonly property var flareA: root.flares[0]
    readonly property var flareB: root.flares[1]

    // ---- Surface background -------------------------------------------------
    Shape {
        anchors.fill: parent
        visible: root.reveal > 0.0001 && root.areaHeight > 0.01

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

    // ---- Flares -------------------------------------------------------------
    Flare {
        visible: root.reveal > 0.0001
        fillCorner: root.flareA.corner
        x: root.flareA.x
        y: root.flareA.y
        scale: root.reveal
    }

    Flare {
        visible: root.reveal > 0.0001
        fillCorner: root.flareB.corner
        x: root.flareB.x
        y: root.flareB.y
        scale: root.reveal
    }

    // ---- Content container --------------------------------------------------
    Item {
        id: contentClip

        visible: root.reveal > 0.0001
        x: root.toastX
        y: root.y0
        width: root.toastWidth
        height: root.areaHeight
        clip: true

        ToastContent {
            x: 12
            y: root.alignTop ? 12 : root.areaHeight - root.toastHeight + 12
            width: root.toastWidth - 24
            height: root.toastHeight - 24
            notification: root.notification
            dismissProgress: root.dismissProgress
            onCloseRequested: dismiss => root.requestClose(dismiss)
        }
    }
}
