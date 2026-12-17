import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services
import qs.modules.drawers

// Surface-colored extension attached to the bar edge with concave flares and
// rounded free corners, drawn around the inset popout card. Sides clamped
// flush to another frame edge merge into that frame too (same fillet rules),
// so the popout reads as one shape with the frame even at screen corners.
Item {
    id: root

    property real shellX: 0
    property real shellY: 0
    property real shellWidth: 0
    property real shellHeight: 0

    readonly property string edge: Config.bar.edge
    readonly property int frameThickness: Config.appearance.frameThickness
    readonly property int barThickness: Config.bar.thickness
    readonly property real cutoutX: root.edge === "left" ? root.barThickness : root.frameThickness
    readonly property real cutoutY: root.edge === "top" ? root.barThickness : root.frameThickness
    readonly property real cutoutRight: root.width - (root.edge === "right" ? root.barThickness : root.frameThickness)
    readonly property real cutoutBottom: root.height - (root.edge === "bottom" ? root.barThickness : root.frameThickness)

    readonly property bool verticalBar: root.edge === "left" || root.edge === "right"
    readonly property bool horizontalBar: root.edge === "top" || root.edge === "bottom"
    readonly property bool touchLeft: root.edge === "left"
        || (root.horizontalBar && Math.abs(root.shellX - root.cutoutX) < 0.75)
    readonly property bool touchRight: root.edge === "right"
        || (root.horizontalBar && Math.abs(root.shellX + root.shellWidth - root.cutoutRight) < 0.75)
    readonly property bool touchTop: root.edge === "top"
        || (root.verticalBar && Math.abs(root.shellY - root.cutoutY) < 0.75)
    readonly property bool touchBottom: root.edge === "bottom"
        || (root.verticalBar && Math.abs(root.shellY + root.shellHeight - root.cutoutBottom) < 0.75)

    function px(value: real): string {
        return Number(value).toFixed(2);
    }

    readonly property string backgroundPath: {
        // Overlap every frame-touching side by 1px so there is no seam
        // between this shape and the frame shape in the window.
        const x0 = root.shellX - (root.touchLeft ? 1 : 0);
        const y0 = root.shellY - (root.touchTop ? 1 : 0);
        const x1 = root.shellX + root.shellWidth + (root.touchRight ? 1 : 0);
        const y1 = root.shellY + root.shellHeight + (root.touchBottom ? 1 : 0);
        const r = Math.max(0, Math.min(Appearance.radii.drawer, root.shellWidth, root.shellHeight));
        const rtl = root.touchLeft || root.touchTop ? 0 : r;
        const rtr = root.touchRight || root.touchTop ? 0 : r;
        const rbr = root.touchRight || root.touchBottom ? 0 : r;
        const rbl = root.touchLeft || root.touchBottom ? 0 : r;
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
        const x0 = root.shellX;
        const y0 = root.shellY;
        const x1 = x0 + root.shellWidth;
        const y1 = y0 + root.shellHeight;
        const corners = [
            { name: "topLeft", tv: root.touchLeft, th: root.touchTop, cx: x0, cy: y0 },
            { name: "topRight", tv: root.touchRight, th: root.touchTop, cx: x1, cy: y0 },
            { name: "bottomRight", tv: root.touchRight, th: root.touchBottom, cx: x1, cy: y1 },
            { name: "bottomLeft", tv: root.touchLeft, th: root.touchBottom, cx: x0, cy: y1 }
        ];
        const list = [];
        for (const k of corners) {
            // Both sides attached: square corner under the frame. Neither
            // attached: ordinary rounded free corner. Exactly one attached:
            // square corner plus a concave fillet joining it to the frame.
            if (k.tv === k.th)
                continue;
            if (k.tv) {
                if (k.name === "topLeft")
                    list.push({ corner: "bottomLeft", x: k.cx - 1, y: k.cy - R + 1 });
                else if (k.name === "topRight")
                    list.push({ corner: "bottomRight", x: k.cx - R + 1, y: k.cy - R + 1 });
                else if (k.name === "bottomRight")
                    list.push({ corner: "topRight", x: k.cx - R + 1, y: k.cy - 1 });
                else
                    list.push({ corner: "topLeft", x: k.cx - 1, y: k.cy - 1 });
            } else {
                if (k.name === "topLeft")
                    list.push({ corner: "topRight", x: k.cx - R + 1, y: k.cy - 1 });
                else if (k.name === "topRight")
                    list.push({ corner: "topLeft", x: k.cx - 1, y: k.cy - 1 });
                else if (k.name === "bottomRight")
                    list.push({ corner: "bottomLeft", x: k.cx - 1, y: k.cy - R + 1 });
                else
                    list.push({ corner: "bottomRight", x: k.cx - R + 1, y: k.cy - R + 1 });
            }
        }
        return list;
    }

    // Screen-space bounds of the shell plus all flares, used by the host to
    // clip-reveal the whole popout from the bar edge while its geometry stays
    // at the final connected position.
    readonly property var bounds: {
        const R = Appearance.radii.flare;
        let left = root.shellX - (root.touchLeft ? 1 : 0);
        let top = root.shellY - (root.touchTop ? 1 : 0);
        let right = root.shellX + root.shellWidth + (root.touchRight ? 1 : 0);
        let bottom = root.shellY + root.shellHeight + (root.touchBottom ? 1 : 0);
        for (const f of root.flares) {
            left = Math.min(left, f.x);
            top = Math.min(top, f.y);
            right = Math.max(right, f.x + R);
            bottom = Math.max(bottom, f.y + R);
        }
        return { left: left, top: top, right: right, bottom: bottom };
    }

    Shape {
        anchors.fill: parent

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0
            PathSvg { path: root.backgroundPath }

            Behavior on fillColor {
                CAnim {}
            }
        }
    }

    Repeater {
        model: root.flares

        delegate: Flare {
            required property var modelData

            fillCorner: modelData.corner
            x: modelData.x
            y: modelData.y
        }
    }
}
