import QtQuick
import qs.components
import qs.config
import qs.services
import "../common"

// 200px Cookie9 cover art surrounded by 60 radial visualiser bars (4px wide,
// round caps, primary color) that start just outside the rotating cookie edge
// and grow by up to 38px. The animation is a decorative phase-driven stand-in
// for the reference's cava input (not audio-reactive).
Item {
    id: root

    property bool paneActive: true
    property real phase: 0

    readonly property real coverSize: 200
    readonly property int barCount: 60
    readonly property real spacing: 12
    readonly property real maxMagnitude: (width - root.coverSize) / 2 - root.spacing
    readonly property bool playing: Player.playing && root.paneActive

    implicitWidth: 300

    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            const cx = width / 2;
            const cy = height / 2;
            const half = root.coverSize / 2;
            const strokeWidth = 360 / root.barCount - 8 / 4;
            const coverRot = cover.rotationAngle * Math.PI / 180;

            ctx.strokeStyle = Colors.primary;
            ctx.lineWidth = strokeWidth;
            ctx.lineCap = "round";

            for (let i = 0; i < root.barCount; i++) {
                const localAngle = (i / root.barCount) * Math.PI * 2;
                let value = 0.01;
                if (root.playing) {
                    value = 0.08
                        + 0.42 * Math.abs(Math.sin(root.phase * 1.3 + i * 0.55) * Math.cos(root.phase * 0.7 + i * 0.23))
                        + 0.34 * Math.abs(Math.sin(root.phase * 2.1 + i * 1.27));
                    value = Math.max(0.01, Math.min(1, value));
                }

                const edge = root.cookieEdgeDistance(localAngle - coverRot, half);

                const startR = edge + root.spacing + strokeWidth / 2;
                const endR = startR + value * root.maxMagnitude;
                const cos = Math.cos(localAngle);
                const sin = Math.sin(localAngle);

                ctx.beginPath();
                ctx.moveTo(cx + startR * cos, cy + startR * sin);
                ctx.lineTo(cx + endR * cos, cy + endR * sin);
                ctx.stroke();
            }
        }
    }

    // Distance from the center to the rounded-ish 9-point cookie outline along
    // a ray in the shape's local coordinates.
    function cookieEdgeDistance(angle: real, outerRadius: real): real {
        const innerRadius = outerRadius * 0.8;
        const step = Math.PI * 2 / 9;
        const start = -Math.PI / 2;
        let best = outerRadius;
        let dx = Math.cos(angle);
        let dy = Math.sin(angle);

        for (let i = 0; i < 18; i++) {
            const r1 = i % 2 === 0 ? outerRadius : innerRadius;
            const r2 = (i + 1) % 2 === 0 ? outerRadius : innerRadius;
            const x1 = r1 * Math.cos(start + i * Math.PI / 9);
            const y1 = r1 * Math.sin(start + i * Math.PI / 9);
            const x2 = r2 * Math.cos(start + (i + 1) * Math.PI / 9);
            const y2 = r2 * Math.sin(start + (i + 1) * Math.PI / 9);
            const ex = x2 - x1;
            const ey = y2 - y1;
            const denom = dx * ey - dy * ex;
            if (Math.abs(denom) < 1e-6)
                continue;
            const t = (x1 * ey - y1 * ex) / denom;
            const u = (x1 * dy - y1 * dx) / denom;
            if (t > 0 && u >= 0 && u <= 1 && t < best)
                best = t;
        }
        return best;
    }

    Timer {
        interval: 33
        repeat: true
        running: root.playing
        onTriggered: {
            root.phase += 0.055;
            canvas.requestPaint();
        }
    }

    CoverShape {
        id: cover

        anchors.centerIn: parent
        implicitWidth: root.coverSize
        implicitHeight: root.coverSize
        shape: "Cookie9Sided"
        source: Player.artUrl
        playing: root.playing
        rotateWhenPlaying: true
        rotateDuration: 23500
        iconScale: 0.35
    }

    Connections {
        target: Player
        function onPlayingChanged() { canvas.requestPaint(); }
        function onArtUrlChanged() { canvas.requestPaint(); }
    }

    Connections {
        target: Colors
        function onPrimaryChanged() { canvas.requestPaint(); }
    }
}
