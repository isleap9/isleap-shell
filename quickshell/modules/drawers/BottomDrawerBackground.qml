import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// Surface-colored background for a bottom-edge partial drawer. The top corners
// are rounded; the bottom runs into the frame so there is no seam.
Shape {
    id: root

    property real drawerX: 0
    property real drawerWidth: 0
    property real drawerTop: 0
    property real drawerHeight: 0
    property real bottomY: 0

    anchors.fill: parent
    visible: root.drawerHeight > 0.01 && root.drawerWidth > 0.01

    ShapePath {
        id: path

        readonly property real r: Math.min(Appearance.radii.drawer, root.drawerHeight, root.drawerWidth / 2)
        readonly property real left: root.drawerX
        readonly property real right: root.drawerX + root.drawerWidth
        readonly property real top: root.drawerTop
        readonly property real bottom: root.bottomY

        fillColor: Colors.surface
        strokeColor: "transparent"
        strokeWidth: 0

        startX: path.left + path.r
        startY: path.top
        PathLine { x: path.right - path.r; y: path.top }
        PathArc {
            x: path.right
            y: path.top + path.r
            radiusX: path.r
            radiusY: path.r
            direction: PathArc.Clockwise
        }
        PathLine { x: path.right; y: path.bottom }
        PathLine { x: path.left; y: path.bottom }
        PathLine { x: path.left; y: path.top + path.r }
        PathArc {
            x: path.left + path.r
            y: path.top
            radiusX: path.r
            radiusY: path.r
            direction: PathArc.Clockwise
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
