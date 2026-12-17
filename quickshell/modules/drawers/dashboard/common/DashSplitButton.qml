import QtQuick
import qs.config
import qs.services
import qs.components

// Split tonal button (pill left part + expand circle/rounded square), used for
// the storage disk selector and the media player selector. Clicking either
// half emits `clicked` (the parent cycles through its items).
Row {
    id: root

    property string text: ""
    property string icon: ""
    property bool expanded: false
    property bool disabled: false
    property bool tonal: true
    property real minLeftWidth: 0
    property real horizontalPadding: 12
    property real verticalPadding: 8
    property real labelMaxWidth: -1

    readonly property color colour: root.tonal ? Colors.secondary_container : Colors.primary
    readonly property color textColour: root.tonal ? Colors.on_secondary_container : Colors.on_primary
    readonly property color disabledColour: Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.1)
    readonly property color disabledTextColour: Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.38)
    readonly property real expandWidth: expandIcon.implicitHeight + root.verticalPadding * 2

    signal clicked

    spacing: 2

    Item {
        id: leftButton

        width: Math.max(root.minLeftWidth, textRow.implicitWidth + root.horizontalPadding * 2)
        height: expandBtn.height

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            topRightRadius: 6
            bottomRightRadius: 6
            color: root.disabled ? root.disabledColour : root.colour
            antialiasing: true
        }

        Row {
            id: textRow

            anchors.centerIn: parent
            anchors.horizontalCenterOffset: Math.floor(root.verticalPadding / 4)
            spacing: 8

            DIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.icon.length > 0
                icon: root.icon
                size: 15
                fill: 1
                color: root.disabled ? root.disabledTextColour : root.textColour
            }

            DText {
                id: label

                anchors.verticalCenter: parent.verticalCenter
                size: 12
                text: root.text
                color: root.disabled ? root.disabledTextColour : root.textColour
                elide: Text.ElideRight
                width: root.labelMaxWidth > 0 ? Math.min(implicitWidth, root.labelMaxWidth) : implicitWidth
            }
        }

        DashState {
            anchors.fill: parent
            color: root.textColour
            disabled: root.disabled
            radius: height / 2
            topRightRadius: 6
            bottomRightRadius: 6
            onClicked: root.clicked()
        }
    }

    Rectangle {
        id: expandBtn

        anchors.verticalCenter: parent.verticalCenter
        width: height
        height: expandIcon.implicitHeight + root.verticalPadding * 2
        radius: height / 2
        topLeftRadius: root.expanded ? height / 2 : 6
        bottomLeftRadius: root.expanded ? height / 2 : 6
        color: root.disabled ? root.disabledColour : root.colour
        antialiasing: true

        Behavior on topLeftRadius {
            NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.anim.standardCurve }
        }
        Behavior on bottomLeftRadius {
            NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.anim.standardCurve }
        }

        DIcon {
            id: expandIcon

            anchors.centerIn: parent
            anchors.horizontalCenterOffset: root.expanded ? 0 : -Math.floor(root.verticalPadding / 4)
            icon: "expand_more"
            size: 15
            color: root.disabled ? root.disabledTextColour : root.textColour
            rotation: root.expanded ? 180 : 0

            Behavior on rotation {
                NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.anim.standardCurve }
            }
        }

        DashState {
            anchors.fill: parent
            color: root.textColour
            disabled: root.disabled
            radius: height / 2
            topLeftRadius: root.expanded ? height / 2 : 6
            bottomLeftRadius: root.expanded ? height / 2 : 6
            onClicked: root.clicked()
        }
    }
}
