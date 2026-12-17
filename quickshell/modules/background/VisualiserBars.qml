import QtQuick
import Quickshell
import qs.config
import qs.services
import "../../services/VisualiserMath.js" as VisualiserMath

// Mirrored canvas bars whose heights ease exponentially toward the incoming
// cava targets. A FrameAnimation only runs while active and not settled.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var values: []
    property var displayValues: []
    property color primaryColor: Colors.primary
    property color secondaryColor: Colors.inverse_primary
    property real rounding: screenTokens.radii.medium
    property real spacing: 4
    property real centerGap: 0.2
    property real animationDuration: Appearance.anim.defaultEffects
    property bool active: true

    property var _targets: []
    property bool _settled: true
    readonly property bool settled: root._settled

    function sanitize(list): var {
        const source = Array.isArray(list) ? list : [];
        const out = [];
        for (let i = 0; i < source.length; i++) {
            const value = Number(source[i]);
            out.push(Number.isFinite(value) ? Math.max(0, Math.min(1, value)) : 0);
        }
        return out;
    }

    function advance(dt): void {
        if (!root.active || root._targets.length === 0)
            return;
        const previousSettled = root._settled;
        const elapsed = Number(dt) > 0 ? Number(dt) : 0;
        const result = VisualiserMath.advance(root.displayValues, root._targets, elapsed * 1000, root.animationDuration);
        const changed = result.values.length !== root.displayValues.length
            || result.values.some((value, index) => value !== root.displayValues[index]);
        root.displayValues = result.values;
        root._settled = result.settled;
        if (changed || previousSettled !== result.settled)
            canvas.requestPaint();
    }

    onValuesChanged: {
        root._targets = root.sanitize(root.values);
        if (root.displayValues.length !== root._targets.length)
            root.displayValues = root._targets.map(() => 0);
        root._settled = !root.active;
        canvas.requestPaint();
    }

    onActiveChanged: {
        if (root.active && root._targets.length > 0) {
            root._settled = false;
            canvas.requestPaint();
        }
    }

    onDisplayValuesChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onPrimaryColorChanged: canvas.requestPaint()
    onSecondaryColorChanged: canvas.requestPaint()
    onRoundingChanged: canvas.requestPaint()
    onSpacingChanged: canvas.requestPaint()
    onCenterGapChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            const values = root.displayValues || [];
            const rects = VisualiserMath.barRects({
                width: width,
                height: height,
                count: values.length,
                spacing: root.spacing,
                rounding: root.rounding,
                centerGap: root.centerGap,
                values: values
            });
            if (rects.length === 0)
                return;

            const gradient = ctx.createLinearGradient(0, 0, 0, height);
            gradient.addColorStop(0, root.primaryColor);
            gradient.addColorStop(1, root.secondaryColor);
            ctx.fillStyle = gradient;

            for (const rect of rects) {
                const radius = Math.min(rect.radius, rect.width / 2, rect.height);
                ctx.beginPath();
                ctx.moveTo(rect.x, rect.y + rect.height);
                ctx.lineTo(rect.x, rect.y + radius);
                ctx.quadraticCurveTo(rect.x, rect.y, rect.x + radius, rect.y);
                ctx.lineTo(rect.x + rect.width - radius, rect.y);
                ctx.quadraticCurveTo(rect.x + rect.width, rect.y, rect.x + rect.width, rect.y + radius);
                ctx.lineTo(rect.x + rect.width, rect.y + rect.height);
                ctx.closePath();
                ctx.fill();
            }
        }
    }

    FrameAnimation {
        running: root.active && !root.settled
        onTriggered: root.advance(frameTime)
    }
}
