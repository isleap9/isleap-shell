import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// Concave fillet joining a partial drawer to the frame.
// The item is a square of side `radius`; the filled part is everything outside
// the circle centered on the corner opposite `fillCorner`. `fillCorner` is the
// junction corner that touches the drawer/frame, so scaling from that corner
// makes the flare grow out of the junction.
Item {
    id: root

    property real radius: Appearance.radii.flare
    property string fillCorner: "bottomRight"
    property color color: Colors.surface

    implicitWidth: radius
    implicitHeight: radius

    transformOrigin: {
        switch (fillCorner) {
        case "bottomLeft":
            return Item.BottomLeft;
        case "topLeft":
            return Item.TopLeft;
        case "topRight":
            return Item.TopRight;
        default:
            return Item.BottomRight;
        }
    }

    Shape {
        anchors.fill: parent
        transformOrigin: Item.Center
        rotation: {
            switch (root.fillCorner) {
            case "bottomLeft":
                return 90;
            case "topLeft":
                return 180;
            case "topRight":
                return 270;
            default:
                return 0;
            }
        }

        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            strokeWidth: 0

            // Canonical shape: square (0..R), filled bottom-right region
            // outside the circle centered at the top-left corner.
            startX: root.radius
            startY: 0
            PathLine { x: root.radius; y: root.radius }
            PathLine { x: 0; y: root.radius }
            PathArc {
                x: root.radius
                y: 0
                radiusX: root.radius
                radiusY: root.radius
                direction: PathArc.Counterclockwise
            }

            Behavior on fillColor {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }
    }
}
