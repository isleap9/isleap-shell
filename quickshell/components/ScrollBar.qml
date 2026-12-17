import QtQuick
import qs.components
import qs.config
import qs.services

// Interactive vertical scrollbar overlay for any Flickable (ListView, GridView,
// plain Flickable). Place it as a sibling of the target, sized to the visible
// viewport. Clicking the track jumps there, dragging the thumb scrolls, and
// the wheel works over the bar itself. The thin pill expands on hover/press.
Item {
    id: root

    property Flickable flickable: null
    // Distance scrolled per wheel notch (angleDelta / 120). 0 picks a
    // viewport-relative default so the bar works on any kind of list.
    property real wheelStep: 0

    readonly property bool needed: !!root.flickable
        && root.flickable.height > 0
        && root.flickable.contentHeight > root.flickable.height + 0.5
    readonly property real maxScroll: root.flickable
        ? Math.max(0, root.flickable.contentHeight - root.flickable.height)
        : 0
    readonly property real thumbHeight: {
        if (!root.flickable || root.flickable.height <= 0)
            return 0;
        const ideal = root.flickable.visibleArea.heightRatio * root.height;
        return Math.min(root.height, Math.max(24, ideal));
    }
    readonly property real trackHeight: Math.max(1, root.height - root.thumbHeight)
    readonly property real thumbY: {
        if (!root.flickable || root.maxScroll <= 0)
            return 0;
        const ratio = Math.max(0, Math.min(1, root.flickable.contentY / root.maxScroll));
        return ratio * root.trackHeight;
    }

    property real dragOffset: 0
    property bool dragging: false

    visible: root.needed
    implicitWidth: 14
    width: 14

    function setContentY(y: real): void {
        if (!root.flickable || root.maxScroll <= 0)
            return;
        root.flickable.contentY = Math.max(0, Math.min(root.maxScroll, y));
    }

    function scrollToThumbTop(top: real): void {
        if (!root.flickable || root.maxScroll <= 0)
            return;
        const clamped = Math.max(0, Math.min(root.trackHeight, top));
        root.setContentY((clamped / root.trackHeight) * root.maxScroll);
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 2
        y: root.thumbY
        width: scrollMouse.pressed || scrollMouse.containsMouse ? 6 : 4
        height: root.thumbHeight
        radius: width / 2
        color: scrollMouse.pressed || scrollMouse.containsMouse
            ? Colors.on_surface_variant
            : Colors.outline_variant

        Behavior on width {
            Anim {
                type: Anim.FastSpatial
            }
        }
        Behavior on color {
            CAnim {}
        }
    }

    MouseArea {
        id: scrollMouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        onPressed: point => {
            if (!root.flickable || root.maxScroll <= 0) {
                point.accepted = false;
                return;
            }
            if (point.y >= root.thumbY && point.y <= root.thumbY + root.thumbHeight) {
                root.dragOffset = point.y - root.thumbY;
            } else {
                const half = root.thumbHeight / 2;
                root.dragOffset = half;
                root.scrollToThumbTop(point.y - half);
            }
            root.dragging = true;
        }
        onPositionChanged: point => {
            if (!scrollMouse.pressed || !root.dragging)
                return;
            root.scrollToThumbTop(point.y - root.dragOffset);
        }
        onReleased: root.dragging = false
        onCanceled: root.dragging = false
        onWheel: wheel => {
            if (!root.flickable) {
                wheel.accepted = false;
                return;
            }
            const step = root.wheelStep > 0
                ? root.wheelStep
                : Math.max(48, root.flickable.height / 6);
            const angle = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
            const dy = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : (angle / 120) * step;
            if (dy === 0) {
                wheel.accepted = false;
                return;
            }
            root.setContentY(root.flickable.contentY - dy);
            wheel.accepted = true;
        }
    }
}
