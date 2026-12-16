import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// Surface-colored background for a top-edge partial drawer. The bottom corners
// are rounded; the top runs into the top frame so there is no seam.
Shape {
    id: root

    property real drawerX: 0
    property real drawerWidth: 0
    property real drawerTop: 0
    property real drawerHeight: 0
    property real topY: 0

    anchors.fill: parent
    visible: root.drawerHeight > 0.01 && root.drawerWidth > 0.01

    ShapePath {
        id: path

        readonly property real r: Math.min(Appearance.radii.drawer, root.drawerHeight, root.drawerWidth / 2)
        readonly property real left: root.drawerX
        readonly property real right: root.drawerX + root.drawerWidth
        readonly property real top: root.topY
        readonly property real bottom: root.drawerTop + root.drawerHeight

        fillColor: Colors.surface
        strokeColor: "transparent"
        strokeWidth: 0

        startX: path.left
        startY: path.top
        PathLine { x: path.right; y: path.top }
        PathLine { x: path.right; y: path.bottom - path.r }
        PathArc {
            x: path.right - path.r
            y: path.bottom
            radiusX: path.r
            radiusY: path.r
            direction: PathArc.Clockwise
        }
        PathLine { x: path.left + path.r; y: path.bottom }
        PathArc {
            x: path.left
            y: path.bottom - path.r
            radiusX: path.r
            radiusY: path.r
            direction: PathArc.Clockwise
        }
        PathLine { x: path.left; y: path.top }

        Behavior on fillColor {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }
}
