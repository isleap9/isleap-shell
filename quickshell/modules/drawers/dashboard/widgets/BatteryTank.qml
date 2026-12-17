import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"
import "../common/Units.js" as Units

// Vertical battery tank for laptops, matching the reference: 16px rounded
// secondaryContainer card filled from the bottom with a secondary-colored
// liquid whose contents recolor (primaryContainer / onSecondary), 24px
// battery icon, state text and 28pt percentage with a charging bolt.
StyledRect {
    id: root

    readonly property bool charging: Battery.charging
    property real animPerc: Math.max(0, Math.min(1, Battery.percentage))
    readonly property bool otherWidgets: Config.dashboard.performance.showCpu
        || Config.dashboard.performance.showGpu
        || Config.dashboard.performance.showStorage
        || Config.dashboard.performance.showMemory

    implicitWidth: root.otherWidgets ? 150 : 400
    implicitHeight: 160
    radius: 16
    color: Colors.secondary_container
    clip: true

    Behavior on animPerc {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: 12
        spacing: 0

        TankContents {
            accentColour: Colors.primary
            textColour: Colors.on_surface
            subTextColour: Colors.on_surface_variant
        }
    }

    StyledRect {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        implicitHeight: parent.height * root.animPerc
        color: Colors.secondary
        radius: 4
        clip: true

        TankContents {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 12
            height: layout.height
            accentColour: Colors.primary_container
            textColour: Colors.on_secondary
            subTextColour: Colors.secondary_container
        }
    }

    component TankContents: ColumnLayout {
        id: contents

        required property color accentColour
        required property color textColour
        required property color subTextColour

        spacing: 0

        DIcon {
            Layout.leftMargin: -4
            icon: "battery_full"
            size: 24
            color: contents.accentColour
        }

        DText {
            Layout.fillWidth: true
            text: "Battery"
            size: 14
            color: contents.textColour
        }

        Item { Layout.fillHeight: true }

        DText {
            Layout.alignment: Qt.AlignRight
            text: root.charging
                ? "Charging"
                : (Battery.secondsRemaining > 0
                    ? (Math.floor(Battery.secondsRemaining / 3600) > 0
                        ? Math.floor(Battery.secondsRemaining / 3600) + "h " + Math.floor((Battery.secondsRemaining % 3600) / 60) + "m"
                        : Math.floor(Battery.secondsRemaining / 60) + "m")
                    : "...")
            size: 12
            color: contents.subTextColour
            animate: true
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: -4
            Layout.bottomMargin: -8
            Layout.rightMargin: -4
            spacing: 4

            DIcon {
                icon: "bolt"
                size: 24
                fill: 1
                color: contents.accentColour
                opacity: root.charging ? 1 : 0
                scale: root.charging ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.anim.defaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.defaultEffectsCurve
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: Appearance.anim.fastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.fastSpatialCurve
                    }
                }
            }

            DText {
                text: Units.percentOne(Battery.percentage)
                size: 28
                weight: Font.Medium
                color: contents.accentColour
            }
        }
    }
}
