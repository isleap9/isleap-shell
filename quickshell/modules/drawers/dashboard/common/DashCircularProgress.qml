import QtQuick
import qs.config
import qs.services

// Circular progress ring matching the reference dashboard: round-capped
// filled arc (optionally wavy), separated remaining arc with a small end dot
// and a gap controlled by `spacing`. Children are centered on the ring.
Item {
    id: root

    property real value: 0
    property real startAngle: -90
    property real sweepAngle: 360
    property real strokeWidth: 8
    property real spacing: 8
    property color fgColour: Colors.primary
    property color bgColour: Colors.secondary_container

    property bool wavy: false
    property int waveFrequency: 8
    property int waveDuration: 2000
    property bool wavePaused: false
    property real waveProgress: 0

    property real implicitSize: 64
    property real displayedValue: 0

    readonly property real waveAmplitude: root.wavy ? 0.5 : 0
    readonly property real thickness: root.strokeWidth * (1 + root.waveAmplitude) * 2
    readonly property real size: Math.min(root.width, root.height)
    readonly property real arcRadius: (root.size - root.strokeWidth * (1 + root.waveAmplitude * 2)) / 2
    readonly property real gapAngle: root.arcRadius > 0
        ? ((root.spacing + root.strokeWidth) / root.arcRadius) * (180 / Math.PI)
        : 0
    readonly property real clampedValue: Math.max(1 / 360, Math.min(1, isNaN(root.value) ? 0 : root.value))

    default property alias content: contentArea.data

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    onClampedValueChanged: root.displayedValue = root.clampedValue
    Component.onCompleted: root.displayedValue = root.clampedValue

    Behavior on displayedValue {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    onDisplayedValueChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onStrokeWidthChanged: canvas.requestPaint()
    onSpacingChanged: canvas.requestPaint()
    onFgColourChanged: canvas.requestPaint()
    onBgColourChanged: canvas.requestPaint()
    onWavyChanged: canvas.requestPaint()
    onWaveProgressChanged: canvas.requestPaint()
    onStartAngleChanged: canvas.requestPaint()
    onSweepAngleChanged: canvas.requestPaint()

    NumberAnimation on waveProgress {
        running: root.wavy && !root.wavePaused
        from: 0
        to: 1
        duration: Math.max(1, root.waveDuration)
        loops: Animation.Infinite
        easing.type: Easing.Linear
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            const size = Math.min(width, height);
            const sw = root.strokeWidth;
            const amp = sw * root.waveAmplitude;
            const radius = root.arcRadius;
            if (radius <= 0 || sw <= 0)
                return;

            const cx = width / 2;
            const cy = height / 2;
            const startRad = root.startAngle * Math.PI / 180;
            const sweepRad = root.sweepAngle * Math.PI / 180;
            const val = root.displayedValue;
            const gap = root.gapAngle;
            const full = root.sweepAngle < 360;

            // Remaining (background) arc.
            const remainingSweep = Math.max(1 / 360, root.sweepAngle * (1 - val) - gap * (root.sweepAngle < 360 ? 1 : 2));
            const remainingOpacity = Math.min(1, remainingSweep);
            if (remainingSweep > 0.001 && remainingOpacity > 0.01) {
                const remainStart = (root.startAngle + val * root.sweepAngle + gap) * Math.PI / 180;
                const remainEnd = remainStart + remainingSweep * Math.PI / 180;
                ctx.globalAlpha = remainingOpacity;
                ctx.strokeStyle = root.bgColour;
                ctx.lineWidth = Math.max(0.5, remainingOpacity * sw);
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.arc(cx, cy, radius, remainStart, remainEnd, false);
                ctx.stroke();
                ctx.globalAlpha = 1;
            }

            // Filled arc.
            const drawSweep = sweepRad * val;
            if (drawSweep > 0) {
                ctx.strokeStyle = root.fgColour;
                ctx.lineWidth = sw;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.beginPath();
                if (root.wavy) {
                    const phase = root.waveProgress * 2 * Math.PI;
                    const arcLen = radius * sweepRad;
                    const len = arcLen > 0 ? arcLen : 1;
                    const segments = Math.max(64, Math.ceil(radius * drawSweep));
                    const dTheta = drawSweep / segments;
                    for (let i = 0; i <= segments; i++) {
                        const theta = startRad + i * dTheta;
                        const s = i * dTheta * radius;
                        const phi = root.waveFrequency * 2 * Math.PI * s / len + phase;
                        const r = radius + amp * Math.sin(phi);
                        const px = cx + r * Math.cos(theta);
                        const py = cy + r * Math.sin(theta);
                        if (i === 0)
                            ctx.moveTo(px, py);
                        else
                            ctx.lineTo(px, py);
                    }
                } else {
                    ctx.arc(cx, cy, radius, startRad, startRad + drawSweep, false);
                }
                ctx.stroke();
            }

            // End dot on the remaining arc.
            if (remainingOpacity > 0.01) {
                const dotAngle = (root.startAngle + root.sweepAngle - gap * (root.sweepAngle < 360 ? 0 : 1)) * Math.PI / 180;
                const dotRadius = Math.min(1, remainingSweep) * Math.min(4, sw) / 2;
                if (dotRadius > 0.2) {
                    ctx.globalAlpha = remainingOpacity;
                    ctx.fillStyle = root.fgColour;
                    ctx.beginPath();
                    ctx.arc(cx + radius * Math.cos(dotAngle), cy + radius * Math.sin(dotAngle), dotRadius, 0, Math.PI * 2);
                    ctx.fill();
                    ctx.globalAlpha = 1;
                }
            }
        }
    }

    Item {
        id: contentArea
        anchors.fill: parent
    }
}
