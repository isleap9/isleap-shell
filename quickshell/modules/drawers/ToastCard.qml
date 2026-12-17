pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services

// One notification card inside the shared Toasts drawer. The drawer supplies
// the surface-colored frame extension; the card only animates its own reveal
// and slides with the stack as newer notifications arrive.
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
    property real drawerWidth: 380

    readonly property real toastHeight: 140
    readonly property real gap: 8
    readonly property real inset: 12

    property real reveal: 0
    property real dismissProgress: 0
    property bool closing: false
    property bool pendingDismiss: false

    readonly property real drawerX: alignRight ? cutoutRight - drawerWidth : cutoutLeft
    property real slotTop: alignTop
        ? cutoutTop + stackPos * (toastHeight + gap)
        : cutoutBottom - toastHeight - stackPos * (toastHeight + gap)
    readonly property real areaHeight: toastHeight * reveal
    readonly property real clipY: alignTop ? slotTop : slotTop + toastHeight - areaHeight

    Behavior on slotTop {
        NumberAnimation {
            duration: Appearance.anim.emphasized
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.emphasizedCurve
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

    Item {
        id: contentClip

        visible: root.reveal > 0.0001 && root.areaHeight > 0.01
        x: root.drawerX
        y: root.clipY
        width: root.drawerWidth
        height: root.areaHeight
        clip: true

        ToastContent {
            x: root.inset
            y: root.alignTop ? root.inset : root.areaHeight - root.toastHeight + root.inset
            width: root.drawerWidth - root.inset * 2
            height: root.toastHeight - root.inset * 2
            notification: root.notification
            dismissProgress: root.dismissProgress
            onCloseRequested: dismiss => root.requestClose(dismiss)
        }
    }
}
