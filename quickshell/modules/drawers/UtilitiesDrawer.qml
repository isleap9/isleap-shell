import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services
import qs.modules.drawers.utilities

// Bottom-right frame-corner utilities drawer surface (surface background,
// free top-left corner, flares) plus the clipped card stack content.
Item {
    id: root

    property string screenName: ""
    readonly property var screenCfg: Config.forScreen(screenName)
    readonly property var screenTokens: Appearance.forScreen(screenName)
    property real cutoutLeft: 0
    property real cutoutTop: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property real progress: 0
    property bool active: false

    anchors.fill: parent

    readonly property real contentPadding: 12
    readonly property real fullWidth: Math.min(Drawers.utilitiesWidth, Math.max(0, root.cutoutRight - root.cutoutLeft))
    readonly property real fullHeight: content.implicitHeight + root.contentPadding * 2
    readonly property real areaHeight: root.fullHeight * Math.max(0, Math.min(1, root.progress))
    readonly property real areaX: root.cutoutRight - root.fullWidth
    readonly property real areaY: root.cutoutBottom - root.areaHeight
    readonly property real cornerRadius: Math.max(0, Math.min(screenTokens.radii.drawer, root.fullWidth / 2, root.areaHeight))
    readonly property bool contentHovered: hoverHandler.hovered && root.active

    visible: root.areaHeight > 0.001 && root.fullWidth > 0.01

    readonly property real maskX: root.visible ? root.areaX : 0
    readonly property real maskY: root.visible ? root.areaY : 0
    readonly property real maskWidth: root.visible ? root.fullWidth : 0
    readonly property real maskHeight: root.visible ? root.areaHeight : 0

    readonly property string shapePath: {
        const x0 = root.areaX;
        const x1 = root.cutoutRight;
        const y0 = root.areaY;
        const bottom = root.cutoutBottom;
        const r = root.cornerRadius;
        const P = value => Number(value).toFixed(2);
        return `M ${P(x0 + r)} ${P(y0)} L ${P(x1)} ${P(y0)} L ${P(x1)} ${P(bottom)} L ${P(x0)} ${P(bottom)} L ${P(x0)} ${P(y0 + r)} A ${P(r)} ${P(r)} 0 0 1 ${P(x0 + r)} ${P(y0)} Z`;
    }

    Shape {
        anchors.fill: parent
        visible: root.visible

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0

            PathSvg {
                path: root.shapePath
            }
        }
    }

    Flare {
        visible: root.progress > 0.001 && root.areaHeight > 0.01
        fillCorner: "bottomRight"
        x: root.areaX - radius + 1
        y: root.cutoutBottom - radius + 1
        scale: root.progress
    }

    Flare {
        visible: root.progress > 0.001 && root.areaHeight > 0.01
        fillCorner: "bottomRight"
        x: root.cutoutRight - radius + 1
        y: root.areaY - radius + 1
        scale: root.progress
    }

    Item {
        id: contentClip

        visible: root.progress > 0.0001
        opacity: Math.min(1, Math.max(0, root.progress))
        x: root.areaX
        y: root.areaY
        width: root.fullWidth
        height: root.areaHeight
        clip: true

        HoverHandler {
            id: hoverHandler
            enabled: root.active
        }

        Utilities {
            id: content
            active: root.active
            x: root.contentPadding
            y: contentClip.height - content.implicitHeight - root.contentPadding
            width: Math.max(0, root.fullWidth - root.contentPadding * 2)
            height: implicitHeight
        }
    }
}
