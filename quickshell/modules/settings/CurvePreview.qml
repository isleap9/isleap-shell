import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Visual preview of Caelestia's default spatial and emphasized curves.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 14

    function curveText(curve): string {
        if (!curve || curve.length < 4)
            return "";
        return curve.map(value => Number(value).toFixed(2)).join(", ");
    }

    function replay(): void {
        spatialAnim.stop();
        emphasizedAnim.stop();
        spatialPill.x = 8;
        emphasizedPill.x = 8;
        spatialAnim.start();
        emphasizedAnim.start();
    }

    readonly property var watchedDefaultSpatialCurve: Appearance.anim.defaultSpatialCurve
    readonly property var watchedEmphasizedCurve: Appearance.anim.emphasizedCurve
    readonly property real watchedDefaultSpatial: Appearance.anim.defaultSpatial
    readonly property real watchedNormal: Appearance.anim.normal
    readonly property string watchedCurvePreset: Appearance.anim.curvePreset
    onWatchedDefaultSpatialCurveChanged: root.replay()
    onWatchedEmphasizedCurveChanged: root.replay()
    onWatchedDefaultSpatialChanged: root.replay()
    onWatchedNormalChanged: root.replay()
    onWatchedCurvePresetChanged: root.replay()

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
                text: "Default spatial · " + Appearance.anim.defaultSpatial + " ms"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
                font.weight: screenTokens.fonts.weightMedium
            }

            Text {
                text: root.curveText(Appearance.anim.defaultSpatialCurve)
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.mono
                font.pixelSize: 11
            }
        }

        StyledRect {
            id: spatialTrack
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: 18
            color: Colors.surface_container_highest

            StyledRect {
                id: spatialPill
                x: 8
                y: 4
                width: 40
                height: 28
                radius: 14
                color: Colors.primary
            }

            Anim {
                id: spatialAnim
                target: spatialPill
                property: "x"
                from: 8
                to: spatialTrack.width - spatialPill.width - 8
                type: Anim.DefaultSpatial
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
                text: "Emphasized · " + Appearance.anim.normal + " ms"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
                font.weight: screenTokens.fonts.weightMedium
            }

            Text {
                text: root.curveText(Appearance.anim.emphasizedCurve)
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.mono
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

            Anim {
                id: emphasizedAnim
                target: emphasizedPill
                property: "x"
                from: 8
                to: emphasizedTrack.width - emphasizedPill.width - 8
                type: Anim.Emphasized
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: "Colors use 300 ms slow effects; surfaces use 500 ms default spatial; text and fades use 200 ms default effects."
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }

        PillButton {
            text: "Replay"
            icon: "play_arrow"
            onClicked: root.replay()
        }
    }
}
