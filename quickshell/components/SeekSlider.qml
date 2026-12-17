import QtQuick
import qs.config
import qs.services

// Thin seek/progress slider with drag support. `value` is 0..1; dragging
// emits `moved(fraction)` and `released`. While dragging, `previewValue`
// reports the pointer position so the time label can follow the thumb.
Item {
    id: root

    property real value: 0
    property bool interactive: true
    property color trackColor: Colors.surface_container_highest
    property color fillColor: Colors.primary
    property bool dragging: false
    property real dragValue: 0

    readonly property real current: root.clamp(root.dragging ? root.dragValue : root.value)
    readonly property real previewValue: root.current

    signal moved(real fraction)
    signal released(real fraction)

    implicitWidth: 240
    implicitHeight: 24
    opacity: root.interactive ? 1 : 0.5

    function clamp(v): real {
        const n = Number(v);
        if (!isFinite(n))
            return 0;
        return Math.max(0, Math.min(1, n));
    }

    function valueAt(x: real): real {
        return root.clamp(x / Math.max(1, track.width));
    }

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 4
        radius: 2
        color: root.trackColor
    }

    Rectangle {
        anchors.left: track.left
        anchors.verticalCenter: track.verticalCenter
        width: track.width * root.current
        height: 4
        radius: 2
        color: root.fillColor
    }

    Rectangle {
        anchors.verticalCenter: track.verticalCenter
        x: Math.max(0, Math.min(track.width - width, track.width * root.current - width / 2))
        width: root.dragging ? 14 : 10
        height: width
        radius: width / 2
        color: root.fillColor
        visible: root.interactive

        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.hover
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        enabled: root.interactive
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        onPressed: point => {
            const fraction = root.valueAt(point.x);
            root.dragging = true;
            root.dragValue = fraction;
            root.moved(fraction);
            point.accepted = true;
        }
        onPositionChanged: point => {
            if (!root.dragging)
                return;
            const fraction = root.valueAt(point.x);
            if (Math.abs(fraction - root.dragValue) > 0.0001) {
                root.dragValue = fraction;
                root.moved(fraction);
            }
        }
        onReleased: point => {
            if (!root.dragging)
                return;
            const fraction = root.valueAt(point.x);
            root.dragging = false;
            root.released(fraction);
        }
        onCanceled: root.dragging = false
    }
}
