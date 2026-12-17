import QtQuick
import QtQuick.Shapes
import qs.components
import qs.services
import "M3ShapePaths.js" as ShapePaths

// Material 3 shape rendered from a normalized SVG outline (circle, pill,
// gem, clam shell, cookies, sunny, soft burst, ...). `shape` is one of the
// keys in M3ShapePaths.js. Rotation works like any Item property.
Item {
    id: root

    property string shape: "Circle"
    property color color: Colors.on_surface
    property real implicitSize: 64

    Behavior on color {
        CAnim {}
    }

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    Shape {
        id: outline

        width: 1
        height: 1
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            origin.x: 0
            origin.y: 0
            xScale: root.width
            yScale: root.height
        }

        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            strokeWidth: 0

            PathSvg {
                path: ShapePaths.path(root.shape)
            }
        }
    }
}
