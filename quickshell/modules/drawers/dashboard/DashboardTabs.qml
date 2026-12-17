import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Icon + label tab strip at the top of the dashboard drawer, with a primary
// indicator under the active tab and a thin separator line below it.
Item {
    id: root

    property var tabs: []
    property int currentIndex: 0
    signal selected(int index)

    readonly property int count: root.tabs.length
    readonly property real columnWidth: root.count > 0 ? tabRow.width / root.count : 0
    readonly property int indicatorWidth: 48

    implicitHeight: tabRow.implicitHeight + 4 + 3 + 3 + 1

    function cycle(step: int): void {
        if (root.count < 2)
            return;
        const next = (root.currentIndex + step + root.count) % root.count;
        root.selected(next);
    }

    WheelHandler {
        onWheel: event => {
            const delta = event.angleDelta.y;
            if (delta < 0)
                root.cycle(1);
            else if (delta > 0)
                root.cycle(-1);
        }
    }

    RowLayout {
        id: tabRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 0

        Repeater {
            model: root.tabs

            delegate: Item {
                id: tabButton

                required property int index
                required property var modelData
                readonly property bool current: root.currentIndex === tabButton.index

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Math.max(iconItem.implicitHeight, label.implicitHeight) + 14

                MaterialIcon {
                    id: iconItem
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 4
                    icon: tabButton.modelData.icon
                    size: 22
                    color: tabButton.current ? Colors.primary : Colors.on_surface_variant

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.hover
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }

                Text {
                    id: label
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: iconItem.bottom
                    anchors.topMargin: -2
                    text: tabButton.modelData.label
                    color: tabButton.current ? Colors.primary : Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 12
                    font.weight: tabButton.current ? Appearance.fonts.weightMedium : Appearance.fonts.weightRegular

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.hover
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }

                StateLayer {
                    anchors.fill: undefined
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.implicitHeight
                    radius: Appearance.radii.small
                    tint: tabButton.current ? Colors.primary : Colors.on_surface
                    hovered: mouse.containsMouse
                    pressed: mouse.pressed
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(tabButton.index)
                }
            }
        }
    }

    Rectangle {
        id: indicator

        y: tabRow.implicitHeight + 5
        width: root.indicatorWidth
        height: 3
        radius: 2
        color: Colors.primary
        x: root.columnWidth * (root.currentIndex + 0.5) - width / 2
        visible: root.count > 0

        Behavior on x {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    Rectangle {
        id: separator

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: indicator.bottom
        anchors.topMargin: 4
        height: 1
        color: Colors.outline_variant
        opacity: 0.5
        visible: root.count > 0
    }
}
