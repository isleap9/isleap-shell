pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// One full-screen frame window per screen. Draws the surface-colored frame
// around a rounded cutout (the visible desktop) using the odd-even fill rule.
PanelWindow {
    id: root

    required property ShellScreen modelData

    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    WlrLayershell.namespace: "isleap-frame"

    readonly property int frameThickness: Config.appearance.frameThickness
    readonly property int barThickness: Config.bar.thickness
    readonly property string barEdge: Config.bar.edge

    readonly property int edgeLeft: barEdge === "left" ? barThickness : frameThickness
    readonly property int edgeRight: barEdge === "right" ? barThickness : frameThickness
    readonly property int edgeTop: barEdge === "top" ? barThickness : frameThickness
    readonly property int edgeBottom: barEdge === "bottom" ? barThickness : frameThickness

    readonly property int cutoutX: edgeLeft
    readonly property int cutoutY: edgeTop
    readonly property int cutoutWidth: Math.max(0, width - edgeLeft - edgeRight)
    readonly property int cutoutHeight: Math.max(0, height - edgeTop - edgeBottom)
    readonly property int cutoutRadius: Math.max(
        0,
        Math.min(Config.appearance.frameRadius, Math.floor(Math.min(cutoutWidth, cutoutHeight) / 2))
    )

    // Only the frame ring accepts pointer input; the cutout lets clicks reach
    // windows/desktop underneath. Drawer regions will be added later.
    mask: Region {
        x: 0
        y: 0
        width: root.width
        height: root.height

        Region {
            x: root.cutoutX
            y: root.cutoutY
            width: root.cutoutWidth
            height: root.cutoutHeight
            radius: root.cutoutRadius
            intersection: Intersection.Subtract
        }
    }

    Shape {
        id: frameShape
        anchors.fill: parent
        visible: root.cutoutWidth > 0 && root.cutoutHeight > 0

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0
            fillRule: ShapePath.OddEvenFill

            startX: 0
            startY: 0

            // Outer rectangle
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }

            // Inner rounded rectangle (cutout), clockwise subpath
            PathMove { x: root.cutoutX + root.cutoutRadius; y: root.cutoutY }
            PathLine { x: root.cutoutX + root.cutoutWidth - root.cutoutRadius; y: root.cutoutY }
            PathArc {
                x: root.cutoutX + root.cutoutWidth
                y: root.cutoutY + root.cutoutRadius
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
                direction: PathArc.Clockwise
            }
            PathLine {
                x: root.cutoutX + root.cutoutWidth
                y: root.cutoutY + root.cutoutHeight - root.cutoutRadius
            }
            PathArc {
                x: root.cutoutX + root.cutoutWidth - root.cutoutRadius
                y: root.cutoutY + root.cutoutHeight
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
                direction: PathArc.Clockwise
            }
            PathLine { x: root.cutoutX + root.cutoutRadius; y: root.cutoutY + root.cutoutHeight }
            PathArc {
                x: root.cutoutX
                y: root.cutoutY + root.cutoutHeight - root.cutoutRadius
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
                direction: PathArc.Clockwise
            }
            PathLine { x: root.cutoutX; y: root.cutoutY + root.cutoutRadius }
            PathArc {
                x: root.cutoutX + root.cutoutRadius
                y: root.cutoutY
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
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

    Bar {
        screen: root.modelData
        edge: root.barEdge
        thickness: root.barThickness
    }
}
