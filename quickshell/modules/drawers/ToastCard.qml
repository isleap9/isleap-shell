pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services

// One popup delegate inside the Toasts ListView. Handles the slide-in/out
// motion, horizontal swipe dismissal, and hover-paused auto-expire timer; the
// visual card lives in ToastContent.
Item {
    id: root

    required property var notification
    property int edgeSign: 1
    property bool removing: false
    property bool pendingDismiss: false
    property bool hovered: hoverHandler.hovered
    property bool dragging: dragHandler.active
    property real dragStartX: 0
    property int exitSign: 1
    property real remainingMs: Math.max(1000, Notifs.timeoutSeconds(root.notification) * 1000)

    // Collapsing the delegate height immediately lets the panel background
    // animate closed while the card is still sliding out.
    implicitWidth: width
    implicitHeight: root.removing ? 0 : content.implicitHeight
    height: implicitHeight

    readonly property real slideDistance: Math.max(1, root.width + 14)

    ToastContent {
        id: content
        width: root.width
        height: implicitHeight
        notification: root.notification
        onCloseRequested: dismiss => root.requestClose(dismiss)
    }

    HoverHandler {
        id: hoverHandler
    }

    DragHandler {
        id: dragHandler
        property bool wasDragging: false
        target: null

        onActiveChanged: {
            if (active) {
                wasDragging = true;
                root.dragStartX = root.x;
                enterAnim.stop();
                snapBackAnim.stop();
                exitAnim.stop();
                return;
            }
            if (!wasDragging)
                return;
            wasDragging = false;
            if (root.removing)
                return;
            if (Math.abs(root.x) > root.width * 0.3) {
                root.requestClose(false);
            } else {
                snapBackAnim.start();
            }
        }

        onTranslationChanged: {
            if (!active || root.removing)
                return;
            root.x = root.dragStartX + translation.x;
            if (Math.abs(translation.y) > 20)
                content.expanded = translation.y > 0;
        }
    }

    NumberAnimation {
        id: enterAnim
        target: root
        property: "x"
        to: 0
        duration: Appearance.anim.emphasized
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.emphasizedCurve
    }

    NumberAnimation {
        id: snapBackAnim
        target: root
        property: "x"
        to: 0
        duration: Appearance.anim.emphasized
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.emphasizedCurve
    }

    NumberAnimation {
        id: exitAnim
        target: root
        property: "x"
        to: root.exitSign * root.slideDistance * 1.4
        duration: Appearance.anim.emphasized
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.emphasizedCurve
        onFinished: root.finishClose()
    }

    Timer {
        id: timeoutTimer
        interval: 100
        repeat: true
        running: !root.hovered && !root.dragging && !root.removing
        onTriggered: {
            root.remainingMs = Math.max(0, root.remainingMs - interval);
            if (root.remainingMs <= 0) {
                stop();
                root.requestClose(false);
            }
        }
    }

    Component.onCompleted: {
        const startX = root.edgeSign * root.slideDistance;
        root.x = startX;
        enterAnim.from = startX;
        enterAnim.restart();
    }

    function requestClose(dismissNotification: bool): void {
        if (root.removing)
            return;
        root.removing = true;
        root.pendingDismiss = dismissNotification;
        if (Math.abs(root.x) > root.width * 0.3)
            root.exitSign = root.x >= 0 ? 1 : -1;
        else
            root.exitSign = root.edgeSign;
        enterAnim.stop();
        snapBackAnim.stop();
        exitAnim.restart();
    }

    function finishClose(): void {
        if (root.pendingDismiss && root.notification)
            root.notification.dismiss();
        Notifs.removeToast(root.notification);
    }
}
