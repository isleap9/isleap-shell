import QtQuick
import qs.config
import qs.services
import qs.components

// Round Material icon button matching the reference dashboard: Filled / Tonal
// / Text variants, checked (toggle) colors with a radius change to 12, and a
// pressed radius of 8. `fillWidth` lets a parent row stretch it.
Rectangle {
    id: root

    enum Type {
        Filled,
        Tonal,
        Text
    }

    property string icon: ""
    property int type: DashIconButton.Filled
    property bool checked: false
    property bool isToggle: false
    property bool isRound: false
    property bool shapeMorph: false
    property bool fillWidth: false
    property bool disabled: false
    property bool radiusMorph: true
    property real iconSize: 18
    property real iconWeight: 400
    property real iconGrade: -25
    property real padding: root.type === DashIconButton.Text ? 2 : 8

    property bool internalChecked: root.checked
    readonly property alias pressed: state.pressed
    readonly property alias hovered: state.containsMouse
    readonly property alias stateLayer: state

    readonly property color activeColour: root.type === DashIconButton.Filled ? Colors.primary : Colors.secondary
    readonly property color inactiveColour: {
        if (!root.isToggle && root.type === DashIconButton.Filled)
            return Colors.primary;
        if (root.type === DashIconButton.Filled)
            return Colors.surface_container;
        if (root.type === DashIconButton.Tonal)
            return Colors.secondary_container;
        return "transparent";
    }
    readonly property color activeOnColour: root.type === DashIconButton.Filled
        ? Colors.on_primary
        : (root.type === DashIconButton.Tonal ? Colors.on_secondary : Colors.primary)
    readonly property color inactiveOnColour: {
        if (!root.isToggle && root.type === DashIconButton.Filled)
            return Colors.on_primary;
        return root.type === DashIconButton.Tonal ? Colors.on_secondary_container : Colors.on_surface_variant;
    }
    readonly property color disabledOnColour: Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.38)
    readonly property color onColour: root.disabled
        ? root.disabledOnColour
        : (root.internalChecked ? root.activeOnColour : root.inactiveOnColour)

    signal clicked

    implicitWidth: implicitHeight
    implicitHeight: {
        const h = label.implicitHeight + root.padding * 2;
        return h % 2 !== 0 ? h + 1 : h;
    }

    radius: {
        if (root.radiusMorph && root.pressed)
            return 8;
        if (root.internalChecked)
            return 12;
        if (root.isRound)
            return height / 2;
        return 16;
    }
    color: root.type === DashIconButton.Text
        ? "transparent"
        : (root.disabled
            ? Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.1)
            : (root.internalChecked ? root.activeColour : root.inactiveColour))
    antialiasing: true

    Behavior on radius {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: 300
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.34, 0.88, 0.34, 1, 1, 1]
        }
    }

    onCheckedChanged: root.internalChecked = root.checked
    Component.onCompleted: root.internalChecked = root.checked

    DIcon {
        id: label

        anchors.centerIn: parent
        anchors.verticalCenterOffset: 1
        icon: root.icon
        size: root.iconSize
        weight: root.iconWeight
        grade: root.iconGrade
        fill: !root.isToggle || root.internalChecked ? 1 : 0
        color: root.onColour

        Behavior on fill {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    DashState {
        id: state

        anchors.fill: parent
        color: root.internalChecked ? root.activeOnColour : root.inactiveOnColour
        disabled: root.disabled
        shapeMorph: root.shapeMorph
        radius: root.radius
        onClicked: {
            if (root.isToggle)
                root.internalChecked = !root.internalChecked;
            root.clicked();
        }
    }
}
