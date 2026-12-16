import QtQuick
import qs.components
import qs.config
import qs.services

// Miniature live preview of the frame cutout and bar edge for the Bar page.
// Clicking an edge of the preview selects it too.
Item {
    id: root

    property string edge: "left"
    signal edgePicked(string value)

    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property real previewBar: 30
    readonly property real previewFrame: 8
    readonly property string hoveredEdge: hoverArea.edge

    implicitWidth: 420
    implicitHeight: 196

    StyledRect {
        id: frame
        anchors.fill: parent
        radius: 22
        color: Colors.surface
        border.width: 1
        border.color: Colors.outline_variant

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    StyledRect {
        id: cutout
        radius: 12
        color: Colors.surface_container

        x: root.edge === "left" ? root.previewBar : root.previewFrame
        y: root.edge === "top" ? root.previewBar : root.previewFrame
        width: parent.width - (root.edge === "left" || root.edge === "right" ? root.previewBar : root.previewFrame) - root.previewFrame
        height: parent.height - (root.edge === "top" || root.edge === "bottom" ? root.previewBar : root.previewFrame) - root.previewFrame

        Behavior on x {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }

        // Faux desktop window so the cutout reads as the visible desktop.
        StyledRect {
            anchors.centerIn: parent
            width: Math.min(parent.width - 40, 210)
            height: Math.min(parent.height - 40, 110)
            radius: 12
            color: Colors.surface_container_high
            opacity: 0.85

            Row {
                anchors.centerIn: parent
                spacing: 6
                Rectangle { width: 34; height: 8; radius: 4; color: Colors.primary }
                Rectangle { width: 20; height: 8; radius: 4; color: Colors.secondary_container }
                Rectangle { width: 44; height: 8; radius: 4; color: Colors.tertiary_container }
            }
        }
    }

    StyledRect {
        id: strip
        z: 2
        radius: 14
        color: Colors.surface_container_low

        x: root.edge === "left" ? 0 : root.edge === "right" ? parent.width - root.previewBar : 0
        y: root.edge === "top" ? 0 : root.edge === "bottom" ? parent.height - root.previewBar : 0
        width: root.vertical ? root.previewBar : parent.width
        height: root.vertical ? parent.height : root.previewBar

        Behavior on x {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }

        // Vertical module mock: launcher, workspaces, status, clock, power.
        Column {
            visible: root.vertical
            anchors.centerIn: parent
            spacing: 6

            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 14; height: 14; radius: 7; color: Colors.primary_container }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 10; height: 30; radius: 5; color: Colors.surface_container_highest
                Rectangle { anchors.centerIn: parent; width: 4; height: 14; radius: 2; color: Colors.primary }
            }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 10; height: 20; radius: 5; color: Colors.secondary_container }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 10; height: 4; radius: 2; color: Colors.on_surface_variant }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 10; height: 4; radius: 2; color: Colors.on_surface_variant }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 12; height: 12; radius: 6; color: Colors.tertiary_container }
        }

        // Horizontal module mock.
        Row {
            visible: !root.vertical
            anchors.centerIn: parent
            spacing: 6

            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: Colors.primary_container }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 30; height: 10; radius: 5; color: Colors.surface_container_highest
                Rectangle { anchors.centerIn: parent; width: 14; height: 4; radius: 2; color: Colors.primary }
            }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 20; height: 10; radius: 5; color: Colors.secondary_container }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 8; radius: 4; color: Colors.on_surface_variant }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: Colors.tertiary_container }
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        property string edge: ""

        onPositionChanged: point => {
            const left = point.x < 28;
            const right = point.x > width - 28;
            const top = point.y < 28;
            const bottom = point.y > height - 28;
            if (left) edge = "left";
            else if (right) edge = "right";
            else if (top) edge = "top";
            else if (bottom) edge = "bottom";
            else edge = "";
        }
        onExited: edge = ""
        onClicked: point => {
            const left = point.x < 28;
            const right = point.x > width - 28;
            const top = point.y < 28;
            const bottom = point.y > height - 28;
            if (left) root.edgePicked("left");
            else if (right) root.edgePicked("right");
            else if (top) root.edgePicked("top");
            else if (bottom) root.edgePicked("bottom");
        }
    }
}
