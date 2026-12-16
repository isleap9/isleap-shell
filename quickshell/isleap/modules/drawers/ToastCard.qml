pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// One notification toast attached to the right (and, for the topmost toast,
// the top) frame. The surface-colored background extends into the frame and
// uses Flare fillets at the frame junctions.
Item {
    id: root

    anchors.fill: parent

    required property var notification
    property int stackPos: 0
    property real cutoutTop: 0
    property real cutoutRight: 0

    readonly property real toastWidth: 380
    readonly property real toastHeight: 140
    readonly property real gap: 8
    readonly property bool topmost: stackPos === 0 && Math.abs(toastY - cutoutTop) < 0.5

    property real toastY: cutoutTop + stackPos * (toastHeight + gap)
    property real reveal: 0
    property real dismissProgress: 0
    property bool closing: false
    property bool pendingDismiss: false

    readonly property real areaHeight: toastHeight * reveal
    readonly property real toastLeft: cutoutRight - toastWidth
    readonly property real toastBottom: toastY + areaHeight

    Behavior on toastY {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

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

    // ---- Surface background (topmost: attached to top + right frame) --------
    Shape {
        anchors.fill: parent
        visible: root.topmost && root.reveal > 0.0001 && root.areaHeight > 0.01

        ShapePath {
            id: topPath

            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0

            readonly property real r: Math.min(Appearance.radii.cardLarge, root.areaHeight, root.toastWidth / 2)
            readonly property real leftEdge: root.toastLeft
            readonly property real right: root.width
            readonly property real top: 0
            readonly property real bottomEdge: root.toastBottom

            startX: topPath.leftEdge
            startY: topPath.top
            PathLine { x: topPath.right; y: topPath.top }
            PathLine { x: topPath.right; y: topPath.bottomEdge }
            PathLine { x: topPath.leftEdge + topPath.r; y: topPath.bottomEdge }
            PathArc {
                x: topPath.leftEdge
                y: topPath.bottomEdge - topPath.r
                radiusX: topPath.r
                radiusY: topPath.r
                direction: PathArc.Clockwise
            }
            PathLine { x: topPath.leftEdge; y: topPath.top }

            Behavior on fillColor {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }
    }

    // ---- Surface background (stacked: attached to right frame only) ---------
    Shape {
        anchors.fill: parent
        visible: !root.topmost && root.reveal > 0.0001 && root.areaHeight > 0.01

        ShapePath {
            id: lowerPath

            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0

            readonly property real r: Math.min(Appearance.radii.cardLarge, root.areaHeight / 2, root.toastWidth / 2)
            readonly property real leftEdge: root.toastLeft
            readonly property real right: root.width
            readonly property real top: root.toastY
            readonly property real bottomEdge: root.toastBottom

            startX: lowerPath.leftEdge + lowerPath.r
            startY: lowerPath.top
            PathLine { x: lowerPath.right; y: lowerPath.top }
            PathLine { x: lowerPath.right; y: lowerPath.bottomEdge }
            PathLine { x: lowerPath.leftEdge + lowerPath.r; y: lowerPath.bottomEdge }
            PathArc {
                x: lowerPath.leftEdge
                y: lowerPath.bottomEdge - lowerPath.r
                radiusX: lowerPath.r
                radiusY: lowerPath.r
                direction: PathArc.Clockwise
            }
            PathLine { x: lowerPath.leftEdge; y: lowerPath.top + lowerPath.r }
            PathArc {
                x: lowerPath.leftEdge + lowerPath.r
                y: lowerPath.top
                radiusX: lowerPath.r
                radiusY: lowerPath.r
                direction: PathArc.Clockwise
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
        visible: root.topmost && root.reveal > 0.0001
        fillCorner: "topRight"
        x: root.toastLeft - radius + 1
        y: root.cutoutTop - 1
        scale: root.reveal
    }

    Flare {
        visible: root.topmost && root.reveal > 0.0001
        fillCorner: "topRight"
        x: root.cutoutRight - radius + 1
        y: root.toastBottom - 1
        scale: root.reveal
    }

    Flare {
        visible: !root.topmost && root.reveal > 0.0001
        fillCorner: "bottomRight"
        x: root.cutoutRight - radius + 1
        y: root.toastY - radius + 1
        scale: root.reveal
    }

    Flare {
        visible: !root.topmost && root.reveal > 0.0001
        fillCorner: "topRight"
        x: root.cutoutRight - radius + 1
        y: root.toastBottom - 1
        scale: root.reveal
    }

    // ---- Content container --------------------------------------------------
    Item {
        id: contentClip

        visible: root.reveal > 0.0001
        x: root.toastLeft
        y: root.toastY
        width: root.toastWidth
        height: root.areaHeight
        clip: true

        ToastContent {
            x: 12
            y: 12
            width: root.toastWidth - 24
            height: root.toastHeight - 24
            notification: root.notification
            dismissProgress: root.dismissProgress
            onCloseRequested: dismiss => root.requestClose(dismiss)
        }
    }
}
