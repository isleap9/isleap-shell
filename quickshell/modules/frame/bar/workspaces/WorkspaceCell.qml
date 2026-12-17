pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import ".."
import qs.components
import qs.config
import qs.services

// One workspace cell: shapes, dots, text or icon indicator plus monochrome
// category icons for open windows, with Caelestia-style fluid motion.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    required property string address

    required property bool current
    required property var windows
    required property bool occupied
    required property int iconCount
    required property bool activePill
    required property bool vertical
    required property string displayType
    required property string labelText
    required property string iconName
    required property bool occupiedBg
    required property int maxWindowIcons
    required property bool onOtherMonitor
    required property int slot
    required property int windowIconSize
    required property int windowIconStep
    required property int windowIconGap
    required property var focusedShapes
    property bool showGapBefore: false
    property int gapSpacing: 4

    signal clicked

    readonly property bool shapesStyle: root.displayType === "shapes"
    readonly property bool dotsStyle: root.displayType === "dots"
    readonly property bool textStyle: root.displayType === "text"
        || (root.displayType === "icons" && root.iconName.length === 0)
    readonly property bool iconStyle: root.displayType === "icons" && root.iconName.length > 0
    readonly property real targetExtent: root.iconCount > 0
        ? root.windowIconGap + root.iconCount * root.windowIconStep
        : 0
    property real animatedExtent: root.targetExtent

    property string displayShape: "Circle"

    readonly property color fgColor: root.onOtherMonitor
        ? Colors.outline_variant
        : root.activePill
            ? Colors.on_primary
            : (root.current || root.occupied || root.occupiedBg ? Colors.on_surface : Colors.outline)
    readonly property color iconColor: root.onOtherMonitor
        ? Colors.outline_variant
        : root.activePill ? Colors.on_primary : Colors.on_surface_variant

    width: root.vertical ? root.slot : root.slot + root.animatedExtent
    height: root.vertical ? root.slot + root.animatedExtent : root.slot

    Behavior on animatedExtent {
        NumberAnimation {
            duration: Appearance.anim.defaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        }
    }

    function updateShape(): void {
        if (root.current) {
            const list = root.focusedShapes ?? [];
            root.displayShape = list.length > 0
                ? list[Math.floor(Math.random() * list.length)]
                : "Circle";
        } else {
            root.displayShape = root.occupied ? "Square" : "Circle";
        }
    }

    onCurrentChanged: updateShape()
    onOccupiedChanged: {
        if (!root.current)
            updateShape();
    }
    Component.onCompleted: updateShape()

    // Occupied workspace background (full cell, hidden under the active capsule).
    StyledRect {
        visible: root.occupiedBg && root.occupied && !root.activePill
        opacity: visible ? 1 : 0
        x: 1
        y: 1
        width: root.width - 2
        height: root.height - 2
        radius: Math.min(width, height) / 2
        color: Colors.surface_container_highest

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    // Inner active capsule so the active cell stays readable in the special
    // workspace overlay where there is no external trail highlight.
    StyledRect {
        visible: root.activePill && root.current
        width: root.slot
        height: root.slot
        radius: root.slot / 2
        color: Colors.primary
    }

    // Indicator area (32x32 at the cell origin).
    Item {
        id: indicator
        x: 0
        y: 0
        width: root.slot
        height: root.slot

        // Caelestia shapes style: random Material shape for the active
        // workspace, rounded square for occupied, circle for empty.
        MorphShape {
            visible: root.shapesStyle
            anchors.centerIn: parent
            implicitSize: root.slot
            shape: root.displayShape
            color: root.fgColor
            scale: root.current ? 2 / 3 : root.occupied ? 1 / 3 : 1 / 4

            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.anim.defaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.defaultSpatialCurve
                }
            }
        }

        // Dots style.
        Rectangle {
            visible: root.dotsStyle
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: root.fgColor
            scale: root.current ? 1.25 : 1

            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.anim.defaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.defaultSpatialCurve
                }
            }
            Behavior on color {
                CAnim {}
            }
        }

        // Text / numbers / label style.
        Text {
            visible: root.textStyle
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.labelText
            elide: Text.ElideRight
            color: root.fgColor
            font.family: screenTokens.fonts.ui
            font.pixelSize: 14
            font.weight: root.current || root.occupied ? Font.Medium : Font.Normal

            Behavior on color {
                CAnim {}
            }
        }

        // Icon-rule style, falling back to text when no rule matches.
        MaterialIcon {
            visible: root.iconStyle
            anchors.centerIn: parent
            icon: root.iconName
            size: 20
            color: root.fgColor
        }
    }

    // Monochrome Material category icons for open windows, stacked along the
    // bar. Slots are fixed so icons fade and the cell height animates smoothly.
    Repeater {
        model: root.maxWindowIcons

        delegate: Item {
            id: iconSlot

            required property int index

            readonly property bool present: iconSlot.index < root.iconCount
            readonly property var toplevel: present ? (root.windows[iconSlot.index] ?? null) : null
            readonly property string appId: present ? Hypr.toplevelAppId(toplevel) : ""
            readonly property string symbol: present ? Hypr.appCategoryIcon(appId) : ""

            x: root.vertical
                ? (root.slot - width) / 2
                : root.slot + root.windowIconGap + iconSlot.index * root.windowIconStep
            y: root.vertical
                ? root.slot + root.windowIconGap + iconSlot.index * root.windowIconStep
                : (root.slot - height) / 2
            width: root.windowIconSize
            height: root.windowIconSize
            opacity: present ? 1 : 0
            visible: opacity > 0.001

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            MaterialIcon {
                anchors.centerIn: parent
                icon: iconSlot.symbol
                size: Math.max(12, root.windowIconSize - 2)
                color: root.iconColor

                Behavior on color {
                    CAnim {}
                }
            }
        }
    }

    GapMarkers {
        visible: root.showGapBefore
        vertical: root.vertical
        x: root.vertical ? 0 : -root.gapSpacing / 2
        y: root.vertical ? -root.gapSpacing / 2 : 0
        width: root.vertical ? root.width : 1
        height: root.vertical ? 1 : root.height
    }

    MouseArea {
        id: cellMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
