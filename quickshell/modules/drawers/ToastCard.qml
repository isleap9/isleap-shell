pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../services/NotifRules.js" as NotifRules

// One popup delegate inside the Toasts ListView. Handles the slide-in/out
// motion, horizontal swipe dismissal, and hover-paused auto-expire timer; the
// visual card lives in ToastContent.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    required property var notification
    property int edgeSign: 1
    property bool removing: false
    property bool pendingDismiss: false
    property bool hovered: hoverHandler.hovered
    property bool dragging: dragHandler.active
    property real dragStartX: 0
    property int exitSign: 1
    property real remainingMs: Notifs.expireDelayMs(root.notification)

    implicitWidth: width
    implicitHeight: content.implicitHeight
    height: implicitHeight

    readonly property real slideDistance: Math.max(1, root.width + 14)
    readonly property real clearThreshold: NotifRules.clampClearThreshold(screenCfg.notifications.clearThreshold)
    readonly property real expandThreshold: NotifRules.clampExpandThreshold(screenCfg.notifications.expandThreshold)

    ToastContent {
        id: content
        width: root.width
        height: implicitHeight
        notification: root.notification
        onCloseRequested: dismiss => root.requestClose(dismiss)
    }

    Anim {
        id: enterAnim
        target: root
        property: "x"
        to: 0
        type: Anim.DefaultSpatial
        easing.bezierCurve: Appearance.anim.emphasizedDecelCurve
    }

    Anim {
        id: snapBackAnim
        target: root
        property: "x"
        to: 0
        type: Anim.DefaultSpatial
        easing.bezierCurve: Appearance.anim.emphasizedDecelCurve
    }

    Anim {
        id: exitAnim
        target: root
        property: "x"
        to: root.exitSign * root.slideDistance
        type: Anim.StandardSmall
        onFinished: root.finishClose()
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
            if (Math.abs(root.x) > root.width * root.clearThreshold) {
                root.requestClose(false);
            } else {
                snapBackAnim.start();
            }
        }

        onTranslationChanged: {
            if (!active || root.removing)
                return;
            root.x = root.dragStartX + translation.x;
            if (Math.abs(translation.y) > root.expandThreshold)
                content.expanded = translation.y > 0;
        }
    }

    Timer {
        id: timeoutTimer
        interval: 100
        repeat: true
        running: !root.hovered && !root.dragging && !root.removing && root.remainingMs > 0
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
        if (Math.abs(root.x) > root.width * root.clearThreshold)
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
