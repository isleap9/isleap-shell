import QtQuick
import Quickshell
import qs.config
import qs.services

ShellRoot {
    PanelWindow {
        id: root

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {
            item: testRect
        }

        Rectangle {
            id: testRect
            anchors.centerIn: parent
            width: 280
            height: 160
            radius: Appearance.radii.card
            color: Colors.primary

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }
    }
}
