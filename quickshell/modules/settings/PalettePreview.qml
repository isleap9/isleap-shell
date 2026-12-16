import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Swatch grid of the live Material roles from Colors.qml. Bindings re-evaluate
// when colors.json changes, and ColorAnimation crossfades the swatches.
GridLayout {
    id: root

    columns: 6
    columnSpacing: 10
    rowSpacing: 10

    readonly property var swatches: [
        { name: "primary", color: Colors.primary, on: Colors.on_primary },
        { name: "primary container", color: Colors.primary_container, on: Colors.on_primary_container },
        { name: "secondary", color: Colors.secondary, on: Colors.on_secondary },
        { name: "secondary container", color: Colors.secondary_container, on: Colors.on_secondary_container },
        { name: "tertiary", color: Colors.tertiary, on: Colors.on_tertiary },
        { name: "tertiary container", color: Colors.tertiary_container, on: Colors.on_tertiary_container },
        { name: "error", color: Colors.error, on: Colors.on_error },
        { name: "surface", color: Colors.surface, on: Colors.on_surface },
        { name: "surface container", color: Colors.surface_container, on: Colors.on_surface },
        { name: "surface high", color: Colors.surface_container_high, on: Colors.on_surface },
        { name: "outline", color: Colors.outline, on: Colors.surface },
        { name: "outline variant", color: Colors.outline_variant, on: Colors.on_surface }
    ]

    Repeater {
        model: root.swatches

        delegate: Item {
            required property var modelData

            implicitWidth: 74
            implicitHeight: 66

            StyledRect {
                id: chip
                width: parent.width
                height: 42
                radius: 14
                color: modelData.color
                border.width: 1
                border.color: Colors.outline_variant

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.standard
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: "Aa"
                    color: modelData.on
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 13
                    font.weight: Appearance.fonts.weightMedium

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }
            }

            Text {
                anchors.top: chip.bottom
                anchors.topMargin: 4
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                text: modelData.name
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 10
            }
        }
    }
}
