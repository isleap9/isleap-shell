import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Vertical battery tank shown on the Performance tab when a laptop battery is
// present: secondary container background filled from the bottom.
StyledRect {
    id: root

    radius: 22
    color: Colors.secondary_container
    clip: true

    property real animPerc: Battery.percentage

    onAnimPercChanged: fill.requestPaint()

    Component.onCompleted: root.animPerc = Math.max(0, Math.min(1, Battery.percentage))
    Connections {
        target: Battery
        function onPercentageChanged() {
            root.animPerc = Math.max(0, Math.min(1, Battery.percentage));
        }
    }

    Behavior on animPerc {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    // Filled part is painted on a Canvas so it can follow the animated value
    // smoothly without relayout of the text above it.
    Canvas {
        id: fill
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const h = Math.max(0, Math.min(height, height * root.animPerc));
            if (h <= 0)
                return;
            const r = Math.min(10, h / 2);
            const y = height - h;
            ctx.beginPath();
            ctx.moveTo(0, height);
            ctx.lineTo(0, y + r);
            ctx.quadraticCurveTo(0, y, r, y);
            ctx.lineTo(width - r, y);
            ctx.quadraticCurveTo(width, y, width, y + r);
            ctx.lineTo(width, height);
            ctx.closePath();
            ctx.fillStyle = Colors.secondary;
            ctx.globalAlpha = 0.5;
            ctx.fill();
            ctx.globalAlpha = 1;
        }
    }

    onWidthChanged: fill.requestPaint()
    onHeightChanged: fill.requestPaint()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 2

        MaterialIcon {
            Layout.leftMargin: -4
            icon: "battery_full"
            size: 26
            color: Colors.primary
        }

        Text {
            text: "Battery"
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: 13
            font.weight: Appearance.fonts.weightMedium
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: {
                if (Battery.charging)
                    return "Charging";
                if (Battery.timeText.length > 0)
                    return Battery.timeText;
                return Battery.stateText;
            }
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 11
            elide: Text.ElideRight
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 2

            MaterialIcon {
                visible: Battery.charging
                icon: "bolt"
                size: 20
                color: Colors.primary
            }

            Text {
                text: Math.round(Battery.percentage * 100) + "%"
                color: Colors.primary
                font.family: Appearance.fonts.ui
                font.pixelSize: 24
                font.weight: Appearance.fonts.weightMedium
            }
        }
    }
}
