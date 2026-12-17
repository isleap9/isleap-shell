import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// Interaction state overlay: 8% tint on hover (DefaultEffects) and a 10%
// radial ripple expanding from the press point with the standard 600 ms
// motion, fading with slow effects. Clipped to the rounded shape.
Item {
    id: root

    property bool hovered: false
    property bool pressed: false
    property color tint: Colors.on_surface
    property real radius: 0
    property real topLeftRadius: radius
    property real topRightRadius: radius
    property real bottomLeftRadius: radius
    property real bottomRightRadius: radius
    property real pressX: width / 2
    property real pressY: height / 2
    property real circleRadius: 0
    property real rippleOpacity: 0
    property real endRadiusAtPress: 0

    readonly property real endRadius: Math.sqrt(Math.max(
        distSq(0, 0), distSq(width, 0), distSq(0, height), distSq(width, height)
    )) * 1.3

    anchors.fill: parent
    z: 100
    visible: root.hovered || root.pressed || root.rippleOpacity > 0.001
    clip: true

    function distSq(x: real, y: real): real {
        return (root.pressX - x) ** 2 + (root.pressY - y) ** 2;
    }

    function clampCorner(r: real): real {
        return Math.max(0, Math.min(r, root.width / 2, root.height / 2));
    }

    function startRipple(): void {
        rippleAnim.stop();
        fadeAnim.stop();
        root.circleRadius = 0;
        root.rippleOpacity = 0.1;
        root.endRadiusAtPress = root.endRadius;
        rippleAnim.restart();
    }

    onPressedChanged: {
        if (root.pressed) {
            root.startRipple();
            return;
        }
        if (!rippleAnim.running && root.rippleOpacity > 0)
            fadeAnim.restart();
    }

    onCircleRadiusChanged: {
        if (!root.pressed && root.circleRadius > root.endRadiusAtPress * 0.99 && !fadeAnim.running && root.rippleOpacity > 0)
            fadeAnim.restart();
    }

    Rectangle {
        id: hoverLayer

        anchors.fill: parent
        radius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: root.tint
        opacity: root.hovered || root.pressed ? 0.08 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Shape {
        id: ripple

        anchors.fill: parent
        opacity: root.rippleOpacity
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: root.tint
            fillGradient: RadialGradient {
                centerX: root.pressX
                centerY: root.pressY
                centerRadius: Math.max(1, root.circleRadius)
                focalX: centerX
                focalY: centerY

                GradientStop {
                    position: 0
                    color: root.tint
                }
                GradientStop {
                    position: Math.max(0.01, Math.min(0.99, 1 - 0.2 * root.endRadiusAtPress / Math.max(1, root.circleRadius)))
                    color: root.tint
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(root.tint, Math.max(0, Math.min(1, (root.circleRadius / Math.max(1, root.endRadiusAtPress) - 0.9) / 0.1)))
                }
            }

            startX: root.clampCorner(root.topLeftRadius)
            startY: 0
            PathLine {
                x: root.width - root.clampCorner(root.topRightRadius)
                y: 0
            }
            PathArc {
                relativeX: root.clampCorner(root.topRightRadius)
                relativeY: root.clampCorner(root.topRightRadius)
                radiusX: root.clampCorner(root.topRightRadius)
                radiusY: root.clampCorner(root.topRightRadius)
            }
            PathLine {
                x: root.width
                y: root.height - root.clampCorner(root.bottomRightRadius)
            }
            PathArc {
                relativeX: -root.clampCorner(root.bottomRightRadius)
                relativeY: root.clampCorner(root.bottomRightRadius)
                radiusX: root.clampCorner(root.bottomRightRadius)
                radiusY: root.clampCorner(root.bottomRightRadius)
            }
            PathLine {
                x: root.clampCorner(root.bottomLeftRadius)
                y: root.height
            }
            PathArc {
                relativeX: -root.clampCorner(root.bottomLeftRadius)
                relativeY: -root.clampCorner(root.bottomLeftRadius)
                radiusX: root.clampCorner(root.bottomLeftRadius)
                radiusY: root.clampCorner(root.bottomLeftRadius)
            }
            PathLine {
                x: 0
                y: root.clampCorner(root.topLeftRadius)
            }
            PathArc {
                x: root.clampCorner(root.topLeftRadius)
                y: 0
                radiusX: root.clampCorner(root.topLeftRadius)
                radiusY: root.clampCorner(root.topLeftRadius)
            }
        }
    }

    NumberAnimation {
        id: rippleAnim

        target: root
        property: "circleRadius"
        to: root.endRadius
        duration: Appearance.anim.slowEffects * 2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.standardCurve
    }

    NumberAnimation {
        id: fadeAnim

        target: root
        property: "rippleOpacity"
        to: 0
        duration: Appearance.anim.slowEffects
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.slowEffectsCurve
    }
}
