import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// HH over mm when vertical, HH:mm when horizontal (optionally with date).
Item {
    id: root

    property bool vertical: true

    signal clicked

    readonly property bool use12h: Config.bar.clockFormat === "12h"
    readonly property bool withDate: Config.bar.showDate || Config.bar.clockFormat === "with date"

    readonly property int hour: use12h ? (clock.hours % 12 || 12) : clock.hours
    readonly property string hh: (hour < 10 ? "0" : "") + hour
    readonly property string mm: (clock.minutes < 10 ? "0" : "") + clock.minutes
    readonly property string suffix: clock.hours < 12 ? "AM" : "PM"
    readonly property string dateText: Qt.formatDate(clock.date, "ddd d")

    readonly property int timeSize: 18

    implicitWidth: root.vertical ? Math.max(verticalContent.implicitWidth, 24) : horizontalContent.implicitWidth
    implicitHeight: root.vertical ? verticalContent.implicitHeight : horizontalContent.implicitHeight

    SystemClock {
        id: clock
        enabled: true
        precision: SystemClock.Minutes
    }

    Column {
        id: verticalContent
        visible: root.vertical
        anchors.centerIn: parent
        spacing: -2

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
            visible: root.withDate
            text: root.withDate ? root.dateText : ""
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
        radius: 18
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
