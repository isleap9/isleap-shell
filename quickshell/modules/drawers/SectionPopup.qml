pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services
import qs.modules.drawers.sections

// Compact status popup attached to the bar edge. One popup is shared by the
// audio, network, Bluetooth and battery sections; its content changes while
// the frame geometry stays anchored below/next to the status capsule.
Item {
    id: root

    anchors.fill: parent

    property real cutoutX: 0
    property real cutoutY: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property real anchorX: -1
    property real anchorY: -1
    property real progress: 0
    property bool screenFocused: true
    property string section: Drawers.section

    readonly property string edge: Config.bar.edge
    readonly property bool shown: screenFocused && progress > 0.0001
    readonly property real fullWidth: 368
    property real fullHeight: layout.implicitHeight + 56
    readonly property real contentPadding: 12
    readonly property real anchorCenterX: anchorX >= 0 ? anchorX : cutoutX + (cutoutRight - cutoutX) / 2
    readonly property real anchorCenterY: anchorY >= 0 ? anchorY : cutoutY + (cutoutBottom - cutoutY) / 2

    // When the popup sits close to a perpendicular frame edge, snap it flush
    // so it grows out of the frame instead of leaving a thin gap.
    readonly property real edgeSnap: 56

    readonly property real fullX: {
        if (edge === "right")
            return cutoutRight - fullWidth;
        if (edge === "left")
            return cutoutX;
        const minX = cutoutX;
        const maxX = cutoutRight - fullWidth;
        if (maxX <= minX)
            return cutoutX;
        const raw = anchorCenterX - fullWidth / 2;
        if (raw <= minX + edgeSnap)
            return minX;
        if (raw >= maxX - edgeSnap)
            return maxX;
        return Math.max(minX, Math.min(maxX, raw));
    }
    readonly property real fullY: {
        if (edge === "bottom")
            return cutoutBottom - fullHeight;
        if (edge === "top")
            return cutoutY;
        const minY = cutoutY;
        const maxY = cutoutBottom - fullHeight;
        if (maxY <= minY)
            return cutoutY;
        const raw = anchorCenterY - fullHeight / 2;
        if (raw <= minY + edgeSnap)
            return minY;
        if (raw >= maxY - edgeSnap)
            return maxY;
        return Math.max(minY, Math.min(maxY, raw));
    }

    readonly property real areaX: edge === "right" ? cutoutRight - fullWidth * progress : fullX
    readonly property real areaY: edge === "bottom" ? cutoutBottom - fullHeight * progress : fullY
    readonly property real areaWidth: edge === "left" || edge === "right" ? fullWidth * progress : fullWidth
    readonly property real areaHeight: edge === "top" || edge === "bottom" ? fullHeight * progress : fullHeight

    readonly property real maskX: shown ? areaX : 0
    readonly property real maskY: shown ? areaY : 0
    readonly property real maskWidth: shown ? areaWidth : 0
    readonly property real maskHeight: shown ? areaHeight : 0

    readonly property real rectX: areaX
    readonly property real rectY: areaY
    readonly property real rectWidth: areaWidth
    readonly property real rectHeight: areaHeight
    readonly property real rectRight: rectX + rectWidth
    readonly property real rectBottom: rectY + rectHeight
    readonly property bool attachedLeft: rectWidth > 0.01 && rectHeight > 0.01 && rectX <= cutoutX + 0.5
    readonly property bool attachedRight: rectWidth > 0.01 && rectHeight > 0.01 && rectRight >= cutoutRight - 0.5
    readonly property bool attachedTop: rectWidth > 0.01 && rectHeight > 0.01 && rectY <= cutoutY + 0.5
    readonly property bool attachedBottom: rectWidth > 0.01 && rectHeight > 0.01 && rectBottom >= cutoutBottom - 0.5

    readonly property string headerTitle: {
        switch (section) {
        case "network":
            return "Wi-Fi";
        case "bluetooth":
            return "Bluetooth";
        case "battery":
            return "Battery";
        default:
            return "Audio";
        }
    }
    readonly property string headerIcon: {
        switch (section) {
        case "network":
            return Network.icon;
        case "bluetooth":
            return Bluetooth.icon;
        case "battery":
            return Battery.icon;
        default:
            return Audio.icon;
        }
    }
    readonly property string headerSubtitle: {
        switch (section) {
        case "network":
            if (Network.wiredConnected)
                return "Wired connection active";
            if (!Network.wifiEnabled)
                return "Wi-Fi off";
            return Network.wifiConnected ? Network.activeName : "Not connected";
        case "bluetooth":
            if (!Bluetooth.available)
                return "Unavailable";
            if (!Bluetooth.enabled)
                return "Off";
            return Bluetooth.connected ? "Connected" : (Bluetooth.discovering ? "Scanning..." : "On");
        case "battery":
            return Battery.available ? Battery.stateText : "No battery";
        default:
            return Audio.outputName;
        }
    }

    Behavior on fullHeight {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    function px(value: real): string {
        return Number(value).toFixed(2);
    }

    readonly property string backgroundPath: {
        const x0 = rectX;
        const y0 = rectY;
        const x1 = rectRight;
        const y1 = rectBottom;
        const r = Math.max(0, Math.min(Appearance.radii.drawer, rectWidth, rectHeight));
        const rtl = (!attachedTop && !attachedLeft) ? r : 0;
        const rtr = (!attachedTop && !attachedRight) ? r : 0;
        const rbr = (!attachedBottom && !attachedRight) ? r : 0;
        const rbl = (!attachedBottom && !attachedLeft) ? r : 0;
        const p = root.px;
        let path = `M ${p(x0 + rtl)} ${p(y0)} L ${p(x1 - rtr)} ${p(y0)} `;
        if (rtr > 0)
            path += `A ${p(rtr)} ${p(rtr)} 0 0 1 ${p(x1)} ${p(y0 + rtr)} `;
        path += `L ${p(x1)} ${p(y1 - rbr)} `;
        if (rbr > 0)
            path += `A ${p(rbr)} ${p(rbr)} 0 0 1 ${p(x1 - rbr)} ${p(y1)} `;
        path += `L ${p(x0 + rbl)} ${p(y1)} `;
        if (rbl > 0)
            path += `A ${p(rbl)} ${p(rbl)} 0 0 1 ${p(x0)} ${p(y1 - rbl)} `;
        path += `L ${p(x0)} ${p(y0 + rtl)} `;
        if (rtl > 0)
            path += `A ${p(rtl)} ${p(rtl)} 0 0 1 ${p(x0 + rtl)} ${p(y0)} `;
        return path + "Z";
    }

    readonly property var flares: {
        const R = Appearance.radii.flare;
        const list = [];
        if (root.attachedTop && !root.attachedLeft)
            list.push({ corner: "topRight", x: root.rectX - R + 1, y: root.cutoutY - 1 });
        else if (root.attachedLeft && !root.attachedTop)
            list.push({ corner: "bottomLeft", x: root.cutoutX - 1, y: root.rectY - R + 1 });

        if (root.attachedTop && !root.attachedRight)
            list.push({ corner: "topLeft", x: root.rectRight - 1, y: root.cutoutY - 1 });
        else if (root.attachedRight && !root.attachedTop)
            list.push({ corner: "bottomRight", x: root.cutoutRight - R + 1, y: root.rectY - R + 1 });

        if (root.attachedBottom && !root.attachedRight)
            list.push({ corner: "bottomLeft", x: root.rectRight - 1, y: root.cutoutBottom - R + 1 });
        else if (root.attachedRight && !root.attachedBottom)
            list.push({ corner: "topRight", x: root.cutoutRight - R + 1, y: root.rectBottom - 1 });

        if (root.attachedBottom && !root.attachedLeft)
            list.push({ corner: "bottomRight", x: root.rectX - R + 1, y: root.cutoutBottom - R + 1 });
        else if (root.attachedLeft && !root.attachedBottom)
            list.push({ corner: "topLeft", x: root.cutoutX - 1, y: root.rectBottom - 1 });
        return list;
    }

    Shape {
        anchors.fill: parent
        visible: root.shown && root.areaWidth > 0.01 && root.areaHeight > 0.01

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0
            PathSvg { path: root.backgroundPath }

            Behavior on fillColor {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }
    }

    Repeater {
        model: root.flares

        delegate: Flare {
            required property var modelData

            visible: root.shown
            fillCorner: modelData.corner
            x: modelData.x
            y: modelData.y
            scale: root.progress
        }
    }

    Item {
        id: contentClip

        visible: root.shown && root.areaWidth > 0.01 && root.areaHeight > 0.01
        x: root.areaX
        y: root.areaY
        width: root.areaWidth
        height: root.areaHeight
        clip: true

        StyledRect {
            id: card

            width: root.fullWidth - 24
            height: root.fullHeight - 24
            x: root.edge === "right" ? parent.width - width - 12 : 12
            y: root.edge === "bottom" ? parent.height - height - 12 : 12
            radius: Appearance.radii.card
            color: Colors.surface_container

            ColumnLayout {
                id: layout

                anchors.fill: parent
                anchors.margins: 16
                spacing: 14

                SectionHeader {
                    Layout.fillWidth: true
                    icon: root.headerIcon
                    title: root.headerTitle
                    subtitle: root.headerSubtitle
                    onCloseRequested: Drawers.close()
                }

                Loader {
                    id: sectionLoader

                    Layout.fillWidth: true
                    Layout.preferredHeight: item ? item.implicitHeight : 0
                    sourceComponent: {
                        switch (root.section) {
                        case "network":
                            return networkComp;
                        case "bluetooth":
                            return bluetoothComp;
                        case "battery":
                            return batteryComp;
                        default:
                            return audioComp;
                        }
                    }
                }

                PillButton {
                    Layout.fillWidth: true
                    text: "Open control center"
                    icon: "tune"
                    onClicked: Drawers.open("controlcenter")
                }
            }
        }
    }

    Component { id: audioComp; AudioSection {} }
    Component { id: networkComp; NetworkSection {} }
    Component { id: bluetoothComp; BluetoothSection {} }
    Component { id: batteryComp; BatterySection {} }
}
