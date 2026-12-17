import QtQuick
import qs.config
import qs.services

// Generic circular arc gauge drawn on a Canvas. `value` is normalized 0..1,
// `startAngle`/`sweepAngle` are degrees clockwise from the 3 o'clock position
// (-90 is 12 o'clock; -225 with sweep 270 is the Material open-bottom ring).
// Children are centered on top of the ring.
Item {
    id: root

    property real value: 0
    property real strokeWidth: 6
    property color progressColor: Colors.primary
    property color trackColor: Colors.surface_container_highest
    property real startAngle: -90
    property real sweepAngle: 360
    property bool showTrack: true
    property real animationDuration: Appearance.anim.standard
    property real displayedValue: 0

    default property alias content: contentArea.data

    implicitWidth: 64
    implicitHeight: 64

    Behavior on displayedValue {
        enabled: root.animationDuration > 0
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    Component.onCompleted: root.displayedValue = root.clamp(root.value)
    onValueChanged: root.displayedValue = root.clamp(root.value)
    onDisplayedValueChanged: canvas.requestPaint()
    onStrokeWidthChanged: canvas.requestPaint()
    onProgressColorChanged: canvas.requestPaint()
    onTrackColorChanged: canvas.requestPaint()
    onStartAngleChanged: canvas.requestPaint()
    onSweepAngleChanged: canvas.requestPaint()
    onShowTrackChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    function clamp(v): real {
        const n = Number(v);
        if (!isFinite(n))
            return 0;
        return Math.max(0, Math.min(1, n));
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cx = width / 2;
            const cy = height / 2;
            const sw = Math.min(root.strokeWidth, Math.min(width, height) / 2);
            const r = Math.min(width, height) / 2 - sw / 2 - 1;
            if (r <= 0 || sw <= 0)
                return;

            const start = root.startAngle * Math.PI / 180;
            const sweep = Math.max(-360, Math.min(360, root.sweepAngle)) * Math.PI / 180;
            const fullCircle = Math.abs(root.sweepAngle) >= 359.9;
            const fraction = root.clamp(root.displayedValue);

            ctx.lineWidth = sw;
            ctx.lineCap = "round";

            if (root.showTrack) {
                ctx.strokeStyle = root.trackColor;
                ctx.beginPath();
                if (fullCircle) {
                    ctx.arc(cx, cy, r, 0, Math.PI * 2);
                } else {
                    ctx.arc(cx, cy, r, start, start + sweep, sweep < 0);
                }
                ctx.stroke();
            }

            if (fraction > 0.0005) {
                ctx.strokeStyle = root.progressColor;
                ctx.beginPath();
                if (fullCircle && fraction >= 0.9995) {
                    ctx.arc(cx, cy, r, 0, Math.PI * 2);
                } else {
                    ctx.arc(cx, cy, r, start, start + sweep * fraction, sweep < 0);
                }
                ctx.stroke();
            }
        }
    }

    Item {
        id: contentArea
        anchors.fill: parent
    }
}
