import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services
import qs.modules.drawers

// Surface-colored extension attached to the bar edge with concave flares and
// rounded free corners, drawn around the inset popout card.
Item {
    id: root

    property real shellX: 0
    property real shellY: 0
    property real shellWidth: 0
    property real shellHeight: 0
    property real presence: 1

    readonly property string edge: Config.bar.edge
    readonly property int frameThickness: Config.appearance.frameThickness
    readonly property int barThickness: Config.bar.thickness
    readonly property real cutoutX: root.edge === "left" ? root.barThickness : root.frameThickness
    readonly property real cutoutY: root.edge === "top" ? root.barThickness : root.frameThickness
    readonly property real cutoutRight: root.width - (root.edge === "right" ? root.barThickness : root.frameThickness)
    readonly property real cutoutBottom: root.height - (root.edge === "bottom" ? root.barThickness : root.frameThickness)

    function px(value: real): string {
        return Number(value).toFixed(2);
    }

    readonly property string backgroundPath: {
        const x0 = root.shellX;
        const y0 = root.shellY;
        const x1 = x0 + root.shellWidth;
        const y1 = y0 + root.shellHeight;
        const r = Math.max(0, Math.min(Appearance.radii.drawer, root.shellWidth, root.shellHeight));
        const rtl = root.edge === "top" || root.edge === "left" ? 0 : r;
        const rtr = root.edge === "top" || root.edge === "right" ? 0 : r;
        const rbr = root.edge === "bottom" || root.edge === "right" ? 0 : r;
        const rbl = root.edge === "bottom" || root.edge === "left" ? 0 : r;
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
        if (root.edge === "left") {
            list.push({ corner: "bottomLeft", x: root.cutoutX - R + 1, y: root.shellY - R + 1 });
            list.push({ corner: "topLeft", x: root.cutoutX - 1, y: root.shellY + root.shellHeight - 1 });
        } else if (root.edge === "right") {
            list.push({ corner: "bottomRight", x: root.cutoutRight - R + 1, y: root.shellY - R + 1 });
            list.push({ corner: "topRight", x: root.cutoutRight - R + 1, y: root.shellY + root.shellHeight - 1 });
        } else if (root.edge === "top") {
            list.push({ corner: "topRight", x: root.shellX - R + 1, y: root.cutoutY - 1 });
            list.push({ corner: "topLeft", x: root.shellX + root.shellWidth - 1, y: root.cutoutY - 1 });
        } else {
            list.push({ corner: "bottomLeft", x: root.shellX + root.shellWidth - 1, y: root.cutoutBottom - R + 1 });
            list.push({ corner: "bottomRight", x: root.shellX - R + 1, y: root.cutoutBottom - R + 1 });
        }
        return list;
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
            scale: root.presence
        }
    }
}
