import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../common"

// 200px Cookie9 cover art surrounded by radial visualiser bars driven by the
// shared Cava provider while the Media tab is active. Falls back to the
// procedural animation when cava is unavailable so the UI stays alive.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true
    property real phase: 0
    property bool _cavaHeld: false

    readonly property real coverSize: 200
    readonly property int barCount: Math.max(8, screenCfg.services.visualiserBars || 60)
    readonly property real spacing: 12
    readonly property real maxMagnitude: (width - root.coverSize) / 2 - root.spacing
    readonly property bool playing: Player.playing && root.paneActive
    readonly property bool useCava: Audio.cava.available
        && Array.isArray(Audio.cava.values) && Audio.cava.values.length > 0

    implicitWidth: 300

    function updateCava(): void {
        if (root.paneActive && !root._cavaHeld) {
            Audio.cava.acquire("dashboard-visualiser");
            root._cavaHeld = true;
        } else if (!root.paneActive && root._cavaHeld) {
            Audio.cava.release("dashboard-visualiser");
            root._cavaHeld = false;
        }
    }

    onPaneActiveChanged: root.updateCava()
    Component.onCompleted: root.updateCava()
    Component.onDestruction: {
        if (root._cavaHeld) {
            Audio.cava.release("dashboard-visualiser");
            root._cavaHeld = false;
        }
    }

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
                    if (root.useCava) {
                        const raw = Number(Audio.cava.values[i % Audio.cava.values.length]);
                        value = isFinite(raw) ? Math.max(0.01, Math.min(1, raw)) : 0.01;
                    } else {
                        value = 0.08
                            + 0.42 * Math.abs(Math.sin(root.phase * 1.3 + i * 0.55) * Math.cos(root.phase * 0.7 + i * 0.23))
                            + 0.34 * Math.abs(Math.sin(root.phase * 2.1 + i * 1.27));
                        value = Math.max(0.01, Math.min(1, value));
                    }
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
            if (!root.useCava)
                root.phase += 0.055;
            canvas.requestPaint();
        }
    }

    Connections {
        target: Audio.cava
        function onValuesChanged() {
            if (root.paneActive)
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
