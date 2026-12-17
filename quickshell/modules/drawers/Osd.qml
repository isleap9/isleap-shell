pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services

// Small OSD drawer attached to the edge opposite the bar (volume, optional
// microphone and brightness sliders). Keeps the frame-attached surface and
// flares; the panel content lives in OsdPanel.qml.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    anchors.fill: parent

    property real cutoutX: 0
    property real cutoutY: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property bool screenFocused: true

    readonly property string edge: {
        switch (screenCfg.bar.edge) {
        case "left":
            return "right";
        case "right":
            return "left";
        case "top":
            return "bottom";
        default:
            return "top";
        }
    }
    readonly property real progress: OsdState.progress
    readonly property bool shown: screenFocused && screenCfg.osd.enabled && progress > 0.0001
    readonly property real fullWidth: 300
    readonly property int rowCount: Math.max(1, OsdState.visibleRowCount)
    property real fullHeight: 24 + rowCount * 52 + Math.max(0, rowCount - 1) * 10

    Behavior on fullHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    readonly property real fullX: edge === "right"
        ? cutoutRight - fullWidth
        : edge === "left"
            ? cutoutX
            : cutoutX + (cutoutRight - cutoutX - fullWidth) / 2
    readonly property real fullY: edge === "bottom"
        ? cutoutBottom - fullHeight
        : edge === "top"
            ? cutoutY
            : cutoutY + (cutoutBottom - cutoutY - fullHeight) / 2

    readonly property real areaX: edge === "right" ? cutoutRight - fullWidth * progress : fullX
    readonly property real areaY: edge === "bottom" ? cutoutBottom - fullHeight * progress : fullY
    readonly property real areaWidth: edge === "left" || edge === "right" ? fullWidth * progress : fullWidth
    readonly property real areaHeight: edge === "top" || edge === "bottom" ? fullHeight * progress : fullHeight

    readonly property real maskX: shown ? areaX : 0
    readonly property real maskY: shown ? areaY : 0
    readonly property real maskWidth: shown ? areaWidth : 0
    readonly property real maskHeight: shown ? areaHeight : 0

    readonly property string backgroundPath: {
        const x = areaX;
        const y = areaY;
        const w = areaWidth;
        const h = areaHeight;
        const r = edge === "left" || edge === "right"
            ? Math.min(screenTokens.radii.cardLarge, w, fullHeight / 2)
            : Math.min(screenTokens.radii.cardLarge, h, fullWidth / 2);
        const sx = x.toFixed(2);
        const sy = y.toFixed(2);
        const sw = w.toFixed(2);
        const sh = h.toFixed(2);
        const rr = Math.max(0, r).toFixed(2);
        switch (edge) {
        case "right": {
            const right = root.width.toFixed(2);
            const top = fullY.toFixed(2);
            const bottom = (fullY + fullHeight).toFixed(2);
            return `M ${Number(sx) + Number(rr)} ${top} L ${right} ${top} L ${right} ${bottom} L ${Number(sx) + Number(rr)} ${bottom} A ${rr} ${rr} 0 0 1 ${sx} ${Number(bottom) - Number(rr)} L ${sx} ${Number(top) + Number(rr)} A ${rr} ${rr} 0 0 1 ${Number(sx) + Number(rr)} ${top} Z`;
        }
        case "left": {
            const left = 0;
            const right = (x + w).toFixed(2);
            const top = fullY.toFixed(2);
            const bottom = (fullY + fullHeight).toFixed(2);
            return `M ${left} ${top} L ${Number(right) - Number(rr)} ${top} A ${rr} ${rr} 0 0 1 ${right} ${Number(top) + Number(rr)} L ${right} ${Number(bottom) - Number(rr)} A ${rr} ${rr} 0 0 1 ${Number(right) - Number(rr)} ${bottom} L ${left} ${bottom} Z`;
        }
        case "top": {
            const top = 0;
            const bottom = (y + h).toFixed(2);
            const left = fullX.toFixed(2);
            const right = (fullX + fullWidth).toFixed(2);
            return `M ${Number(left) + Number(rr)} ${top} L ${right} ${top} L ${right} ${Number(bottom) - Number(rr)} A ${rr} ${rr} 0 0 1 ${Number(right) - Number(rr)} ${bottom} L ${Number(left) + Number(rr)} ${bottom} A ${rr} ${rr} 0 0 1 ${left} ${Number(bottom) - Number(rr)} L ${left} ${top} Z`;
        }
        default: {
            const bottom = root.height.toFixed(2);
            const top = y.toFixed(2);
            const left = fullX.toFixed(2);
            const right = (fullX + fullWidth).toFixed(2);
            return `M ${Number(left) + Number(rr)} ${top} L ${Number(right) - Number(rr)} ${top} A ${rr} ${rr} 0 0 1 ${right} ${Number(top) + Number(rr)} L ${right} ${bottom} L ${left} ${bottom} L ${left} ${Number(top) + Number(rr)} A ${rr} ${rr} 0 0 1 ${Number(left) + Number(rr)} ${top} Z`;
        }
        }
    }

    // ---- Surface background -------------------------------------------------
    Shape {
        anchors.fill: parent
        visible: root.shown && root.areaWidth > 0.01 && root.areaHeight > 0.01

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0

            PathSvg {
                path: root.backgroundPath
            }

            Behavior on fillColor {
                CAnim {}
            }
        }
    }

    // ---- Flares -------------------------------------------------------------
    Flare {
        visible: root.shown
        fillCorner: {
            switch (root.edge) {
            case "right":
                return "bottomRight";
            case "left":
                return "bottomLeft";
            case "top":
                return "topRight";
            default:
                return "bottomRight";
            }
        }
        x: root.edge === "right"
            ? root.cutoutRight - radius + 1
            : root.edge === "left"
                ? root.cutoutX - 1
                : root.fullX - radius + 1
        y: root.edge === "top"
            ? root.cutoutY - 1
            : root.edge === "bottom"
                ? root.cutoutBottom - radius + 1
                : root.fullY - radius + 1
        scale: root.progress
    }

    Flare {
        visible: root.shown
        fillCorner: {
            switch (root.edge) {
            case "right":
                return "topRight";
            case "left":
                return "topLeft";
            case "top":
                return "topLeft";
            default:
                return "bottomLeft";
            }
        }
        x: root.edge === "right"
            ? root.cutoutRight - radius + 1
            : root.edge === "left"
                ? root.cutoutX - 1
                : root.fullX + root.fullWidth - 1
        y: root.edge === "top"
            ? root.cutoutY - 1
            : root.edge === "bottom"
                ? root.cutoutBottom - radius + 1
                : root.fullY + root.fullHeight - 1
        scale: root.progress
    }

    // ---- Content ------------------------------------------------------------
    Item {
        id: contentClip

        visible: root.shown && root.areaWidth > 0.01 && root.areaHeight > 0.01
        opacity: Math.min(1, Math.max(0, root.progress))
        x: root.areaX
        y: root.areaY
        width: root.areaWidth
        height: root.areaHeight
        clip: true

        StyledRect {
            id: card

            width: root.fullWidth - 24
            height: root.fullHeight - 24
            x: root.edge === "left" ? 12 : root.edge === "right" ? parent.width - width - 12 : 12
            y: root.edge === "bottom" ? parent.height - height - 12 : 12
            radius: 24
            color: Colors.surface_container

            HoverHandler {
                enabled: root.shown
                onHoveredChanged: OsdState.setHovered(hovered)
            }

            OsdPanel {
                anchors.fill: parent
            }
        }
    }
}
