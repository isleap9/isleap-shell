import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "common"

// Tab strip matching the reference dashboard: icon over label, filled icon
// and primary label for the current tab, a 3 px primary indicator whose width
// tracks the current tab content, and a 1 px outlineVariant separator.
Item {
    id: root

    property var tabs: []
    property int currentIndex: 0
    signal selected(int index)

    readonly property int count: root.tabs.length
    readonly property real columnWidth: root.count > 0 ? tabRow.width / root.count : 0
    readonly property real currentContentWidth: {
        const c = tabRepeater.count;
        if (c === 0)
            return 0;
        const delegateItem = tabRepeater.itemAt(Math.min(root.currentIndex, c - 1));
        return delegateItem ? delegateItem.contentWidth : 0;
    }

    implicitHeight: 5 + tabRow.implicitHeight + 5 + 3 + 1

    function cycle(step: int): void {
        if (root.count < 2)
            return;
        root.selected((root.currentIndex + step + root.count) % root.count);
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

    Item {
        id: tabRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 5
        implicitHeight: barRow.implicitHeight

        RowLayout {
            id: barRow

            anchors.fill: parent
            spacing: 0

            Repeater {
                id: tabRepeater
                model: root.tabs

                delegate: Item {
                    id: tabColumn

                    required property int index
                    required property var modelData
                    readonly property bool current: root.currentIndex === tabColumn.index
                    readonly property real contentWidth: content.implicitWidth

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: content.implicitHeight

                    Item {
                        id: content

                        anchors.centerIn: parent
                        implicitWidth: Math.max(iconItem.implicitWidth, labelText.implicitWidth)
                        implicitHeight: iconItem.implicitHeight + labelText.implicitHeight
                        width: implicitWidth
                        height: implicitHeight

                        DIcon {
                            id: iconItem

                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: labelText.top
                            icon: tabColumn.modelData.icon
                            size: 18
                            fill: tabColumn.current ? 1 : 0
                            color: tabColumn.current ? Colors.primary : Colors.on_surface_variant

                            Behavior on fill {
                                NumberAnimation {
                                    duration: Appearance.anim.defaultEffects
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.anim.defaultEffectsCurve
                                }
                            }
                            Behavior on color {
                                ColorAnimation {
                                    duration: Appearance.anim.slowEffects
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.anim.slowEffectsCurve
                                }
                            }
                        }

                        DText {
                            id: labelText

                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            size: 12
                            text: tabColumn.modelData.label
                            color: tabColumn.current ? Colors.primary : Colors.on_surface_variant

                            Behavior on color {
                                ColorAnimation {
                                    duration: Appearance.anim.slowEffects
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.anim.slowEffectsCurve
                                }
                            }
                        }

                        DashState {
                            anchors.fill: parent
                            anchors.topMargin: -5
                            anchors.bottomMargin: -5
                            radius: 12
                            color: tabColumn.current ? Colors.primary : Colors.on_surface
                            onClicked: root.selected(tabColumn.index)
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: indicator

        y: 5 + tabRow.implicitHeight + 5
        height: 3
        width: root.currentContentWidth
        radius: height / 2
        color: Colors.primary
        visible: root.count > 0
        x: root.columnWidth * root.currentIndex + (root.columnWidth - width) / 2

        Behavior on x {
            NumberAnimation {
                duration: Appearance.anim.defaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.defaultSpatialCurve
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.defaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.defaultSpatialCurve
            }
        }
    }

    Rectangle {
        id: separator

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: indicator.bottom
        height: 1
        color: Colors.outline_variant
        visible: root.count > 0
    }
}
