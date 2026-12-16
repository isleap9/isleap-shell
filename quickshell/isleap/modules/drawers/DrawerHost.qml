pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services
import qs.modules.drawers

// Per-screen drawer renderer. Partial drawers draw their surface-colored
// background plus Flare fillets inside the cutout; the full-height right
// drawer is drawn by Frame's cutout shrinking (the frame shape itself becomes
// the drawer surface), so there is no seam at any point of the animation.
Item {
    id: root

    anchors.fill: parent

    property string screenName: ""

    readonly property bool isTarget: Drawers.targetScreen === "" || Drawers.targetScreen === screenName

    readonly property int frameThickness: Config.appearance.frameThickness
    readonly property int barThickness: Config.bar.thickness
    readonly property string barEdge: Config.bar.edge

    readonly property int edgeLeft: barEdge === "left" ? barThickness : frameThickness
    readonly property int edgeRight: barEdge === "right" ? barThickness : frameThickness
    readonly property int edgeTop: barEdge === "top" ? barThickness : frameThickness
    readonly property int edgeBottom: barEdge === "bottom" ? barThickness : frameThickness

    readonly property real controlCenterWidth: Config.drawers.controlCenterWidth
    readonly property real controlCenterProgress: root.isTarget ? Drawers.controlCenterProgress : 0
    readonly property real controlCenterInset: controlCenterWidth * controlCenterProgress

    readonly property real cutoutX: edgeLeft
    readonly property real cutoutY: edgeTop
    readonly property real cutoutRight: width - edgeRight - controlCenterInset
    readonly property real cutoutBottom: height - edgeBottom
    readonly property real cutoutWidth: Math.max(0, cutoutRight - cutoutX)
    readonly property real cutoutHeight: Math.max(0, cutoutBottom - cutoutY)

    // ---- Launcher: bottom edge, centered, partial width --------------------
    readonly property real launcherFullWidth: Config.drawers.launcherWidth
    property real launcherFullHeight: launcherContent.implicitHeight + root.contentPadding * 2
    readonly property real launcherProgress: root.isTarget ? Drawers.launcherProgress : 0
    readonly property real launcherX: cutoutX + (cutoutWidth - launcherFullWidth) / 2
    readonly property real launcherWidth: Math.min(launcherFullWidth, Math.max(0, cutoutWidth))
    readonly property real launcherAreaHeight: launcherFullHeight * launcherProgress
    readonly property real launcherTop: cutoutBottom - launcherAreaHeight

    Behavior on launcherFullHeight {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    // ---- Toast: top-right corner, attached to top and right ----------------
    readonly property real toastFullWidth: 380
    readonly property real toastFullHeight: 140
    readonly property real toastProgress: root.isTarget ? Drawers.toastProgress : 0
    readonly property real toastWidth: toastFullWidth
    readonly property real toastX: cutoutRight - toastFullWidth
    readonly property real toastY: cutoutY
    readonly property real toastAreaHeight: toastFullHeight * toastProgress

    // ---- Control center: right edge, full height ---------------------------
    readonly property real controlCenterLeft: cutoutRight
    readonly property real controlCenterAreaWidth: Math.max(0, controlCenterWidth * controlCenterProgress)

    readonly property int contentPadding: 12

    // Launcher background (surface color, free top corners, extends into the
    // bottom frame so there is no seam along the junction).
    Shape {
        id: launcherBackground
        anchors.fill: parent
        visible: root.launcherProgress > 0.0001 && root.launcherAreaHeight > 0.01

        ShapePath {
            id: launcherPath

            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0

            readonly property real r: Math.min(Appearance.radii.drawer, root.launcherAreaHeight, root.launcherWidth / 2)
            readonly property real left: root.launcherX
            readonly property real right: root.launcherX + root.launcherWidth
            readonly property real top: root.launcherTop
            readonly property real bottom: root.height

            startX: launcherPath.left + launcherPath.r
            startY: launcherPath.top
            PathLine { x: launcherPath.right - launcherPath.r; y: launcherPath.top }
            PathArc {
                x: launcherPath.right
                y: launcherPath.top + launcherPath.r
                radiusX: launcherPath.r
                radiusY: launcherPath.r
                direction: PathArc.Clockwise
            }
            PathLine { x: launcherPath.right; y: launcherPath.bottom }
            PathLine { x: launcherPath.left; y: launcherPath.bottom }
            PathLine { x: launcherPath.left; y: launcherPath.top + launcherPath.r }
            PathArc {
                x: launcherPath.left + launcherPath.r
                y: launcherPath.top
                radiusX: launcherPath.r
                radiusY: launcherPath.r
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

    Flare {
        visible: root.launcherProgress > 0.0001
        fillCorner: "bottomRight"
        x: root.launcherX - radius + 1
        y: root.cutoutBottom - radius + 1
        scale: root.launcherProgress
    }

    Flare {
        visible: root.launcherProgress > 0.0001
        fillCorner: "bottomLeft"
        x: root.launcherX + root.launcherWidth - 1
        y: root.cutoutBottom - radius + 1
        scale: root.launcherProgress
    }

    // Launcher content clipped to the growing drawer area, anchored to the
    // bottom so it is revealed upward as the drawer opens.
    Item {
        id: launcherClip
        visible: root.launcherProgress > 0.0001
        x: root.launcherX
        y: root.launcherTop
        width: root.launcherWidth
        height: root.launcherAreaHeight
        clip: true

        Launcher {
            id: launcherContent
            active: root.isTarget && Drawers.current === "launcher"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.contentPadding
            width: Math.min(implicitWidth, parent.width - root.contentPadding * 2)
            height: implicitHeight
        }
    }

    // Toast background (surface color, free bottom-left corner, extends into
    // the top and right frame).
    Shape {
        id: toastBackground
        anchors.fill: parent
        visible: root.toastProgress > 0.0001 && root.toastAreaHeight > 0.01

        ShapePath {
            id: toastPath

            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0

            readonly property real r: Math.min(Appearance.radii.cardLarge, root.toastAreaHeight, root.toastWidth / 2)
            readonly property real left: root.toastX
            readonly property real right: root.width
            readonly property real top: 0
            readonly property real bottom: root.toastY + root.toastAreaHeight

            startX: toastPath.left
            startY: toastPath.top
            PathLine { x: toastPath.right; y: toastPath.top }
            PathLine { x: toastPath.right; y: toastPath.bottom }
            PathLine { x: toastPath.left + toastPath.r; y: toastPath.bottom }
            PathArc {
                x: toastPath.left
                y: toastPath.bottom - toastPath.r
                radiusX: toastPath.r
                radiusY: toastPath.r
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

    Flare {
        visible: root.toastProgress > 0.0001
        fillCorner: "topRight"
        x: root.toastX - radius + 1
        y: root.toastY - 1
        scale: root.toastProgress
    }

    Flare {
        visible: root.toastProgress > 0.0001
        fillCorner: "topRight"
        x: root.cutoutRight - radius + 1
        y: root.toastY + root.toastAreaHeight - 1
        scale: root.toastProgress
    }

    // Placeholder toast content.
    StyledRect {
        visible: root.toastProgress > 0.0001
        x: root.toastX + root.contentPadding
        y: root.toastY + root.contentPadding
        width: Math.max(0, root.toastWidth - root.contentPadding * 2)
        height: Math.max(0, root.toastAreaHeight - root.contentPadding * 2)
        radius: Math.min(Appearance.radii.card, height / 2)
        color: Colors.surface_container
    }

    // Placeholder control center content. The drawer band itself is filled by
    // Frame's surface shape as the cutout shrinks.
    StyledRect {
        id: controlCenterContent
        visible: root.controlCenterProgress > 0.0001
        x: root.controlCenterLeft + root.contentPadding
        y: root.cutoutY + root.contentPadding
        width: Math.max(0, root.controlCenterAreaWidth - root.contentPadding * 2)
        height: Math.max(0, root.cutoutHeight - root.contentPadding * 2)
        radius: Math.min(Appearance.radii.card, width / 2)
        color: Colors.surface_container
    }
}
