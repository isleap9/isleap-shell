import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Visual preview of the current standard and emphasized motion curves.
ColumnLayout {
    id: root

    spacing: 14

    function curveText(curve): string {
        if (!curve || curve.length < 4)
            return "";
        return curve.map(value => Number(value).toFixed(2)).join(", ");
    }

    function replay(): void {
        standardAnim.stop();
        emphasizedAnim.stop();
        standardPill.x = 8;
        emphasizedPill.x = 8;
        standardAnim.start();
        emphasizedAnim.start();
    }

    Connections {
        target: Appearance.anim
        function onStandardCurveChanged() { root.replay(); }
        function onEmphasizedCurveChanged() { root.replay(); }
        function onStandardChanged() { root.replay(); }
        function onEmphasizedChanged() { root.replay(); }
    }

    Timer {
        interval: 120
        running: true
        onTriggered: root.replay()
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Standard · " + Appearance.anim.standard + " ms"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.secondary
                font.weight: Appearance.fonts.weightMedium
            }

            Text {
                text: root.curveText(Appearance.anim.standardCurve)
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.mono
                font.pixelSize: 11
            }
        }

        StyledRect {
            id: standardTrack
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: 18
            color: Colors.surface_container_highest

            StyledRect {
                id: standardPill
                x: 8
                y: 4
                width: 40
                height: 28
                radius: 14
                color: Colors.primary
            }

            NumberAnimation {
                id: standardAnim
                target: standardPill
                property: "x"
                from: 8
                to: standardTrack.width - standardPill.width - 8
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Emphasized · " + Appearance.anim.emphasized + " ms"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.secondary
                font.weight: Appearance.fonts.weightMedium
            }

            Text {
                text: root.curveText(Appearance.anim.emphasizedCurve)
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.mono
                font.pixelSize: 11
            }
        }

        StyledRect {
            id: emphasizedTrack
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: 18
            color: Colors.surface_container_highest

            StyledRect {
                id: emphasizedPill
                x: 8
                y: 4
                width: 40
                height: 28
                radius: 14
                color: Colors.secondary
            }

            NumberAnimation {
                id: emphasizedAnim
                target: emphasizedPill
                property: "x"
                from: 8
                to: emphasizedTrack.width - emphasizedPill.width - 8
                duration: Appearance.anim.emphasized
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.emphasizedCurve
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: "Curves apply to drawer, hover, switch and color animations."
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            wrapMode: Text.WordWrap
        }

        PillButton {
            text: "Replay"
            icon: "play_arrow"
            onClicked: root.replay()
        }
    }
}
