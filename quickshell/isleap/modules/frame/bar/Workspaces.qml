pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.services

// Workspace capsule: pills (default), dots or numbers.
// Click a workspace to focus it; scroll to move to the next/previous one.
StyledRect {
    id: root

    property var screen: null
    property bool vertical: true

    readonly property int count: Math.max(1, Config.bar.workspaceCount)
    readonly property string style: Config.bar.workspaceStyle
    readonly property int activeId: {
        const monitor = Hypr.monitorFor(root.screen);
        return monitor?.activeWorkspace?.id ?? Hypr.focusedWorkspace?.id ?? 1;
    }
    readonly property int activeIndex: (activeId >= 1 && activeId <= count) ? activeId - 1 : -1

    readonly property int slot: 32
    readonly property int padding: 6
    readonly property int capsuleThickness: 44

    implicitWidth: vertical ? capsuleThickness : count * slot + padding * 2
    implicitHeight: vertical ? count * slot + padding * 2 : capsuleThickness
    color: Colors.surface_container
    radius: capsuleThickness / 2

    // Moving highlight shared by all three styles.
    StyledRect {
        id: highlight
        visible: root.activeIndex >= 0
        color: root.style === "numbers" ? Colors.surface_container_highest : Colors.primary

        width: root.style === "pills"
            ? (root.vertical ? 8 : 32)
            : root.style === "dots" ? 10 : 26
        height: root.style === "pills"
            ? (root.vertical ? 32 : 8)
            : root.style === "dots" ? 10 : 26
        radius: root.style === "pills" ? 4 : root.style === "dots" ? 5 : 13

        x: root.vertical
            ? (root.width - width) / 2
            : root.padding + root.activeIndex * root.slot + (root.slot - width) / 2
        y: root.vertical
            ? root.padding + root.activeIndex * root.slot + (root.slot - height) / 2
            : (root.height - height) / 2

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
        Behavior on radius {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    Repeater {
        model: root.count

        delegate: Item {
            id: workspaceSlot

            required property int index
            readonly property bool current: root.activeIndex === index

            x: root.vertical ? 0 : root.padding + index * root.slot
            y: root.vertical ? root.padding + index * root.slot : 0
            width: root.vertical ? root.width : root.slot
            height: root.vertical ? root.slot : root.height

            Rectangle {
                visible: root.style !== "numbers" && !workspaceSlot.current
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: 4
                color: Colors.outline

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.hover
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }
            }

            Text {
                visible: root.style === "numbers"
                anchors.centerIn: parent
                text: String(workspaceSlot.index + 1)
                color: workspaceSlot.current ? Colors.primary : Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 14
                font.weight: workspaceSlot.current ? Font.Medium : Font.Normal

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.hover
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }
            }

            StateLayer {
                radius: root.slot / 2
                hovered: slotMouse.containsMouse
                pressed: slotMouse.pressed
            }

            MouseArea {
                id: slotMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hypr.focusWorkspace(workspaceSlot.index + 1)
            }
        }
    }

    WheelHandler {
        onWheel: event => {
            if (event.angleDelta.y === 0)
                return;
            Hypr.cycleWorkspace(event.angleDelta.y < 0 ? 1 : -1, root.count, root.screen);
        }
    }
}
