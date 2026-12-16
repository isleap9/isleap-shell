import QtQuick
import qs.config
import qs.services

// Thick Material 3 pill slider. `value` is normalized to 0..1; parent binds
// it to the live service value and applies updates from `moved`. While the
// pointer is down, the internal drag value drives the fill so slow backends
// (e.g. brightnessctl) stay responsive.
Item {
    id: root

    property real value: 0
    property string icon: ""
    property string label: ""
    property bool showValue: false
    property bool interactive: true
    property real stepSize: 0.05

    property color trackColor: Colors.surface_container_highest
    property color fillColor: Colors.primary
    property color iconColor: Colors.on_primary

    property bool dragging: false
    property real dragValue: 0

    readonly property real current: root.clamp(root.dragging ? root.dragValue : root.value)
    readonly property int percent: Math.round(root.current * 100)

    signal moved(real value)

    implicitWidth: 240
    implicitHeight: 52
    opacity: root.interactive && root.enabled ? 1 : 0.45

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.anim.hover
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    function clamp(v): real {
        const n = Number(v);
        if (Number.isNaN(n))
            return 0;
        return Math.max(0, Math.min(1, n));
    }

    function valueFromX(x: real): real {
        return clamp(x / Math.max(1, width));
    }

    StyledRect {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.trackColor

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    Rectangle {
        id: fill
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(root.height, track.width * root.current)
        height: root.height
        radius: height / 2
        color: root.fillColor
        antialiasing: true

        Behavior on width {
            enabled: !root.dragging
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

    MaterialIcon {
        id: iconItem
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: root.icon.length > 0
        icon: root.icon
        size: 22
        color: root.iconColor

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label.length > 0
            text: root.label
            color: root.current > 0.72 ? Colors.on_primary : Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
            font.weight: Font.Medium
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showValue
            text: root.percent + "%"
            color: root.current > 0.68 ? Colors.on_primary : Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            font.weight: Font.Medium
        }
    }

    StateLayer {
        visible: root.interactive && root.enabled
        radius: root.height / 2
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive && root.enabled
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        onPressed: point => {
            const v = root.valueFromX(point.x);
            root.dragging = true;
            root.dragValue = v;
            root.moved(v);
            point.accepted = true;
        }
        onPositionChanged: point => {
            if (!root.dragging)
                return;
            const v = root.valueFromX(point.x);
            if (Math.abs(v - root.dragValue) > 0.0001) {
                root.dragValue = v;
                root.moved(v);
            }
        }
        onReleased: root.dragging = false
        onCanceled: root.dragging = false
        onWheel: wheel => {
            const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
            if (delta === 0)
                return;
            const next = root.clamp(root.current + (delta > 0 ? root.stepSize : -root.stepSize));
            root.moved(next);
            wheel.accepted = true;
        }
    }
}
