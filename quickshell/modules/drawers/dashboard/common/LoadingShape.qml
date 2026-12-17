import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services
import "../../../frame/bar/workspaces/ShapeMorph.js" as ShapeMorph

// Spring-morphed Material loading shape matching Caelestia's
// LoadingIndicator: outline morphs every 650 ms with a damped spring,
// accumulates rotation, and slowly spins with a 4666 ms linear rotation.
Item {
    id: root

    property bool containsIcon: false
    property bool animated: true
    property real implicitSize: 38
    property color color: Colors.primary

    readonly property var shapes: root.containsIcon
        ? ["SoftBurst", "Cookie9Sided", "Pill", "Sunny", "Cookie4Sided", "Oval"]
        : ["SoftBurst", "Cookie9Sided", "Pentagon", "Pill", "Sunny", "Cookie4Sided", "Oval"]

    property int shapeIndex: 0
    property var fromPoints: ShapeMorph.sample(root.shapes[0])
    property var toPoints: root.fromPoints
    property real morphProgress: 1
    property string pathData: ShapeMorph.toPath(root.fromPoints)

    property real cRotation: 0
    property real lRotation: 0
    property real thisLRotation: 0
    property real morphScaleValue: 1
    property bool springSettled: true
    property real springStartedAt: 0

    property real stiffness: 180
    property real dampingRatio: 0.6
    property real visibilityThreshold: 0.075
    property int morphAnimRotation: 60
    property real morphScale: 0.14

    readonly property real springDuration: {
        const wn = Math.sqrt(root.stiffness);
        const r = -root.dampingRatio * wn;
        const c = 1 / Math.sqrt(1 - root.dampingRatio * root.dampingRatio);
        return Math.log(root.visibilityThreshold / c) / r;
    }
    readonly property real springMaxVelocity: {
        const wn = Math.sqrt(root.stiffness);
        const z = root.dampingRatio;
        const factor = Math.exp(-z * Math.acos(z) / Math.sqrt(1 - z * z));
        return wn * factor;
    }

    implicitWidth: implicitSize
    implicitHeight: implicitSize
    rotation: root.cRotation + root.lRotation + root.thisLRotation
    scale: root.morphScaleValue

    Behavior on color {
        CAnim {}
    }

    function springAt(t: real): var {
        const wn = Math.sqrt(root.stiffness);
        const za = root.dampingRatio * wn;
        const wd = wn * Math.sqrt(1 - root.dampingRatio * root.dampingRatio);
        const r = za / wd;
        const pos = 1 - Math.exp(-za * t) * (Math.cos(wd * t) + r * Math.sin(wd * t));
        const vel = Math.exp(-za * t) * (wn * wn / wd) * Math.sin(wd * t);
        return [pos, vel];
    }

    function refreshPath(): void {
        if (root.morphProgress >= 1)
            root.pathData = ShapeMorph.toPath(root.toPoints);
        else
            root.pathData = ShapeMorph.toPath(ShapeMorph.interpolate(root.fromPoints, root.toPoints, root.morphProgress));
    }

    function nextShape(): void {
        const current = root.morphProgress >= 1
            ? root.toPoints
            : ShapeMorph.interpolate(root.fromPoints, root.toPoints, root.morphProgress);
        root.lRotation = (root.lRotation + root.thisLRotation) % 360;
        root.thisLRotation = 0;
        root.shapeIndex = (root.shapeIndex + 1) % root.shapes.length;
        root.fromPoints = current;
        root.toPoints = ShapeMorph.align(current, ShapeMorph.sample(root.shapes[root.shapeIndex]));
        root.morphProgress = 0;
        root.springStartedAt = Date.now();
        root.springSettled = false;
        root.refreshPath();
    }

    onContainsIconChanged: {
        root.shapeIndex = 0;
        root.fromPoints = ShapeMorph.sample(root.shapes[0]);
        root.toPoints = root.fromPoints;
        root.morphProgress = 1;
        root.refreshPath();
    }

    FrameAnimation {
        running: root.animated && !root.springSettled
        onTriggered: {
            const t = (Date.now() - root.springStartedAt) / 1000;
            if (t >= root.springDuration) {
                root.springSettled = true;
                root.morphProgress = 1;
                root.thisLRotation = root.morphAnimRotation;
                root.morphScaleValue = 1;
                root.refreshPath();
                return;
            }
            const values = root.springAt(t);
            root.morphProgress = Math.min(1, values[0]);
            root.thisLRotation = values[0] * root.morphAnimRotation;
            root.morphScaleValue = 1 + values[1] * root.morphScale / root.springMaxVelocity;
            root.refreshPath();
        }
    }

    Timer {
        interval: 650
        repeat: true
        triggeredOnStart: true
        running: root.animated
        onTriggered: root.nextShape()
    }

    NumberAnimation on cRotation {
        running: root.animated
        from: 0
        to: 360
        duration: 4666
        loops: Animation.Infinite
        easing.type: Easing.Linear
    }

    Shape {
        id: outline

        width: 1
        height: 1
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            origin.x: 0
            origin.y: 0
            xScale: root.width
            yScale: root.height
        }

        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            strokeWidth: 0
            PathSvg {
                path: root.pathData
            }
        }
    }
}
