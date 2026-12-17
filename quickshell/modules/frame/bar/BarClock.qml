import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// HH over mm when vertical, HH:mm when horizontal. Configurable date, icon,
// seconds and pill background (Config.bar.clock.*).
StyledRect {
    id: root

    property bool vertical: true

    signal clicked

    readonly property bool use12h: Config.bar.clockFormat === "12h"
    readonly property bool withDate: Config.bar.showDate || Config.bar.clockFormat === "with date"
    readonly property bool showIcon: Config.bar.clock.showIcon
    readonly property bool showSeconds: Config.bar.clock.showSeconds
    readonly property bool background: Config.bar.clock.background
    readonly property int padding: root.background ? 8 : 0

    readonly property int hour: use12h ? (clock.hours % 12 || 12) : clock.hours
    readonly property string hh: (hour < 10 ? "0" : "") + hour
    readonly property string mm: (clock.minutes < 10 ? "0" : "") + clock.minutes
    readonly property string ss: (clock.seconds < 10 ? "0" : "") + clock.seconds
    readonly property string suffix: clock.hours < 12 ? "AM" : "PM"
    readonly property string dateText: Qt.formatDate(clock.date, "ddd d")

    readonly property int timeSize: 18

    implicitWidth: root.vertical
        ? Math.max(verticalContent.implicitWidth, 24) + root.padding * 2
        : horizontalContent.implicitWidth + root.padding * 2
    implicitHeight: root.vertical
        ? verticalContent.implicitHeight + root.padding * 2
        : horizontalContent.implicitHeight + root.padding * 2

    color: root.background ? Colors.surface_container : "transparent"
    radius: root.background ? (root.vertical ? root.width / 2 : root.height / 2) : 18

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }
    Behavior on radius {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    SystemClock {
        id: clock
        enabled: true
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Column {
        id: verticalContent
        visible: root.vertical
        anchors.centerIn: parent
        spacing: 0

        MaterialIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.showIcon
            icon: "calendar_month"
            size: 18
            color: Colors.on_surface_variant
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.withDate
            text: root.withDate ? root.dateText : ""
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 10
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.hh
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: root.timeSize
            font.weight: Font.Medium
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.mm
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: root.timeSize
            font.weight: Font.Medium
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.showSeconds
            text: root.showSeconds ? root.ss : ""
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 11
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.use12h
            text: root.use12h ? root.suffix : ""
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 10
        }
    }

    Row {
        id: horizontalContent
        visible: !root.vertical
        anchors.centerIn: parent
        spacing: 6

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showIcon
            icon: "calendar_month"
            size: 18
            color: Colors.on_surface_variant
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.hh + ":" + root.mm
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: root.timeSize
            font.weight: Font.Medium
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showSeconds
            text: root.showSeconds ? ":" + root.ss : ""
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.mono
            font.pixelSize: 11
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.use12h
            text: root.use12h ? root.suffix : ""
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 10
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.withDate
            text: root.withDate ? root.dateText : ""
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 11
        }
    }

    StateLayer {
        radius: root.radius
        hovered: clockMouse.containsMouse
        pressed: clockMouse.pressed
    }

    MouseArea {
        id: clockMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
