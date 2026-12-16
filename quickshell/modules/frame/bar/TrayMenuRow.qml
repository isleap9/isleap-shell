pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

// One Material 3 row inside the system tray menu.
Item {
    id: root

    property string label: ""
    property string iconSource: ""
    property string iconText: ""
    property bool separator: false
    property int checkType: QsMenuButtonType.None
    property bool checked: false
    property bool hasChildren: false

    signal activated

    implicitWidth: content.implicitWidth + 24
    implicitHeight: root.separator ? 9 : 40
    opacity: root.enabled ? 1 : 0.38

    Rectangle {
        visible: root.separator
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        width: parent.width - 24
        height: 1
        color: Colors.outline_variant
    }

    Rectangle {
        id: highlight
        visible: !root.separator
        anchors.fill: parent
        radius: 10
        antialiasing: true
        color: mouse.containsMouse && root.enabled ? Colors.surface_container_highest : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.hover
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    RowLayout {
        id: content
        visible: !root.separator
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        MaterialIcon {
            visible: root.checkType !== QsMenuButtonType.None
            Layout.preferredWidth: visible ? 18 : 0
            icon: {
                if (root.checkType === QsMenuButtonType.RadioButton)
                    return root.checked ? "radio_button_checked" : "radio_button_unchecked";
                return root.checked ? "check_box" : "check_box_outline_blank";
            }
            size: 18
            color: root.checked ? Colors.primary : Colors.on_surface_variant
        }

        IconImage {
            visible: root.iconSource !== ""
            Layout.preferredWidth: visible ? 18 : 0
            Layout.preferredHeight: 18
            implicitSize: 18
            source: root.iconSource
        }

        MaterialIcon {
            visible: root.iconText !== ""
            Layout.preferredWidth: visible ? 18 : 0
            icon: root.iconText
            size: 18
            color: Colors.on_surface_variant
        }

        Text {
            Layout.fillWidth: true
            text: root.label
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        MaterialIcon {
            visible: root.hasChildren
            Layout.preferredWidth: visible ? 18 : 0
            icon: "chevron_right"
            size: 18
            color: Colors.on_surface_variant
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        visible: !root.separator
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
