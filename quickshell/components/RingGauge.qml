import QtQuick
import Quickshell
import qs.config
import qs.services

// Circular progress ring (Canvas-based, cheap for 2 s polling). The displayed
// value animates to `value` with the standard curve.
Item {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property real value: 0
    property real thickness: 10
    property color progressColor: Colors.primary
    property color trackColor: Colors.surface_container_highest
    property color textColor: Colors.on_surface
    property int labelSize: 20
    property string label: ""
    property bool showLabel: true
    property real animationDuration: Appearance.anim.defaultSpatial
    property real displayedValue: 0

    implicitWidth: 96
    implicitHeight: 96

    Behavior on displayedValue {
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }

    Component.onCompleted: root.displayedValue = Math.max(0, Math.min(100, root.value))
    onValueChanged: root.displayedValue = Math.max(0, Math.min(100, root.value))
    onDisplayedValueChanged: canvas.requestPaint()
    onProgressColorChanged: canvas.requestPaint()
    onTrackColorChanged: canvas.requestPaint()
    onThicknessChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cx = width / 2;
            const cy = height / 2;
            const r = Math.min(width, height) / 2 - root.thickness / 2 - 1;
            if (r <= 0)
                return;
            ctx.lineWidth = root.thickness;
            ctx.lineCap = "round";
            ctx.strokeStyle = root.trackColor;
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2);
            ctx.stroke();

            const fraction = Math.max(0, Math.min(1, root.displayedValue / 100));
            if (fraction > 0.001) {
                const start = -Math.PI / 2;
                ctx.strokeStyle = root.progressColor;
                ctx.beginPath();
                ctx.arc(cx, cy, r, start, start + fraction * Math.PI * 2);
                ctx.stroke();
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.showLabel
        text: root.label.length > 0 ? root.label : Math.round(root.displayedValue) + "%"
        color: root.textColor
        font.family: screenTokens.fonts.ui
        font.pixelSize: root.labelSize
        font.weight: screenTokens.fonts.weightMedium
    }
}
