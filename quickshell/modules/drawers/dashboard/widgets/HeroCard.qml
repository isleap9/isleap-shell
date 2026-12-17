import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"
import "../common/Units.js" as Units

// CPU/GPU hero card matching the reference: 4px usage ring around the icon,
// 16pt accent label, 12pt model sub-label, 24pt usage percentage inside a
// Material shape (cookie-4 / sunny / soft-burst by load) with "Usage" above
// it, and a thermometer + 8px temperature bar along the bottom.
StyledRect {
    id: root

    property string icon: "memory"
    property string label: "CPU"
    property string subLabel: ""
    property color accent: Colors.primary
    property real usage: 0          // 0..1
    property real temperature: -1   // degrees Celsius

    readonly property bool hot: root.temperature > 90
    readonly property string usageShape: root.usage >= 0.8
        ? "SoftBurst"
        : (root.usage >= 0.4 ? "Sunny" : "Cookie4Sided")

    radius: 28
    color: Colors.surface_container
    implicitWidth: 400
    implicitHeight: Math.max(tempProg.implicitHeight + detailsRow.implicitHeight + 16,
        usageShapeItem.implicitSize + usageLabel.implicitHeight) + 16 * 2

    DashCircularProgress {
        id: tempProg

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 16
        fgColour: root.accent
        bgColour: Colors.secondary_container
        spacing: 4
        strokeWidth: 4
        implicitSize: Math.max(progIcon.implicitWidth, progIcon.implicitHeight) + 12 * 2
        value: root.usage

        DIcon {
            id: progIcon

            anchors.centerIn: parent
            icon: root.icon
            size: 18
            color: root.accent
        }
    }

    ColumnLayout {
        anchors.left: tempProg.right
        anchors.right: usageShapeItem.left
        anchors.verticalCenter: tempProg.verticalCenter
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 4

        DText {
            text: root.label
            size: 16
            weight: Font.Medium
            color: root.accent
        }

        DText {
            Layout.fillWidth: true
            text: root.subLabel
            size: 12
            color: Colors.on_surface_variant
            elide: Text.ElideRight
        }
    }

    ColumnLayout {
        id: detailsRow

        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 20
        spacing: 4

        RowLayout {
            Layout.leftMargin: -4
            spacing: 4

            DIcon {
                Layout.topMargin: 1
                icon: root.hot ? "thermometer_alert" : "thermometer"
                size: 18
                fill: 1
                color: root.hot ? Colors.error : root.accent
            }

            DText {
                text: Units.formatSensorTemp(root.temperature)
                size: 14
                color: Colors.on_surface
            }
        }

        DashProgressBar {
            value: root.temperature / 100
            implicitHeight: 8
            fgColour: root.accent
            bgColour: Colors.secondary_container
        }
    }

    M3Shape {
        id: usageShapeItem

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 12
        implicitSize: 100
        color: Colors.secondary_container
        shape: root.usageShape

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.slowEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.slowEffectsCurve
            }
        }

        DText {
            anchors.centerIn: parent
            text: Units.percentOne(root.usage)
            color: root.accent
            size: 24
            weight: Font.Medium
        }
    }

    DText {
        id: usageLabel

        anchors.bottom: usageShapeItem.top
        anchors.horizontalCenter: usageShapeItem.horizontalCenter
        text: "Usage"
        color: Colors.on_surface_variant
        size: 12
    }
}
