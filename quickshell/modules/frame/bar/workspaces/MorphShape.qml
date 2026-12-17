import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services
import "ShapeMorph.js" as ShapeMorph

// Material shape with smooth outline morphing between shape changes, modeled
// on Caelestia's MaterialShape usage (expressive spatial morph + slow effects
// colour transition).
Item {
    id: root

    property string shape: "Circle"
    property color color: Colors.on_surface
    property real implicitSize: 32
    property int animationDuration: Appearance.anim.defaultSpatial
    property var animationCurve: Appearance.anim.defaultSpatialCurve

    property real progress: 1
    property var fromPoints: null
    property var toPoints: null
    property string pathData: ""
    property bool ready: false

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    function currentPoints(): var {
        if (!root.fromPoints || !root.toPoints)
            return null;
        if (root.progress >= 1)
            return root.toPoints;
        return ShapeMorph.interpolate(root.fromPoints, root.toPoints, root.progress);
    }

    function refreshPath(): void {
        if (!root.fromPoints || !root.toPoints) {
            root.pathData = "";
            return;
        }
        const points = root.progress >= 1
            ? root.toPoints
            : ShapeMorph.interpolate(root.fromPoints, root.toPoints, root.progress);
        root.pathData = ShapeMorph.toPath(points);
    }

    function applyShape(name: string, animate: bool): void {
        const target = ShapeMorph.sample(name);
        if (target.length === 0)
            return;
        if (!root.fromPoints || !root.toPoints || !animate || root.animationDuration <= 0) {
            morphAnim.stop();
            root.fromPoints = target;
            root.toPoints = target;
            root.progress = 1;
            root.refreshPath();
            return;
        }
        const current = root.currentPoints();
        const aligned = ShapeMorph.align(current, target);
        morphAnim.stop();
        root.fromPoints = current;
        root.toPoints = aligned;
        root.progress = 0;
        morphAnim.restart();
    }

    onShapeChanged: {
        if (!root.ready) {
            root.applyShape(root.shape, false);
            root.ready = true;
        } else {
            root.applyShape(root.shape, true);
        }
    }

    onProgressChanged: {
        if (root.ready)
            root.refreshPath();
    }

    Component.onCompleted: {
        if (!root.ready) {
            root.applyShape(root.shape, false);
            root.ready = true;
        }
    }

    NumberAnimation {
        id: morphAnim
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: root.animationDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root.animationCurve
        onFinished: {
            root.fromPoints = root.toPoints;
            root.progress = 1;
            root.refreshPath();
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.slowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.slowEffectsCurve
        }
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
