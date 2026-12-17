import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// Interaction state layer: 8% tint on hover and a 10% radial ripple that
// expands from the press point, clipped to the (per-corner) rounded shape.
MouseArea {
    id: root

    property bool disabled: false
    property bool shapeMorph: false
    property bool manualHover: false
    property bool manualPress: false
    property color color: Colors.on_surface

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

    readonly property real stateOpacity: root.containsMouse || root.manualHover ? 0.08 : 0
    readonly property real endRadius: (Math.sqrt(Math.max(distSq(0, 0), distSq(width, 0), distSq(0, height), distSq(width, height)))
        + (root.shapeMorph ? 24 : 0)) * 1.3

    anchors.fill: parent
    enabled: !root.disabled
    hoverEnabled: true
    cursorShape: root.disabled ? Qt.ArrowCursor : Qt.PointingHandCursor

    function distSq(x: real, y: real): real {
        return (root.pressX - x) ** 2 + (root.pressY - y) ** 2;
    }

    function clampCorner(r: real): real {
        return Math.max(0, Math.min(r, root.width / 2, root.height / 2));
    }

    function startRipple(x: real, y: real): void {
        root.pressX = x;
        root.pressY = y;
        rippleAnim.stop();
        fadeAnim.stop();
        root.circleRadius = 0;
        root.rippleOpacity = 0.1;
        root.endRadiusAtPress = root.endRadius;
        rippleAnim.restart();
    }

    onPressed: event => root.startRipple(event.x, event.y)

    onPressedChanged: {
        if (!(pressed || root.manualPress) && !rippleAnim.running && root.rippleOpacity > 0)
            fadeAnim.restart();
    }

    onManualPressChanged: {
        if (!(pressed || root.manualPress) && root.circleRadius > root.endRadiusAtPress * 0.99 && !fadeAnim.running)
            fadeAnim.restart();
    }

    onCircleRadiusChanged: {
        if (!(pressed || root.manualPress) && root.circleRadius > root.endRadiusAtPress * 0.99 && !fadeAnim.running)
            fadeAnim.restart();
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: root.color
        opacity: root.stateOpacity

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.anim.hover
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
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
            fillColor: root.color
            fillGradient: RadialGradient {
                centerX: root.pressX
                centerY: root.pressY
                centerRadius: root.circleRadius
                focalX: centerX
                focalY: centerY

                GradientStop {
                    position: 0
                    color: root.color
                }
                GradientStop {
                    position: Math.max(0.01, Math.min(0.99, 1 - 0.2 * root.endRadius / Math.max(1, root.circleRadius)))
                    color: root.color
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(root.color, Math.max(0, Math.min(1, (root.circleRadius / Math.max(1, root.endRadius) - 0.9) / 0.1)))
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
