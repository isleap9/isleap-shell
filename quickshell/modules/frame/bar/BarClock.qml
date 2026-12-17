import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// HH over mm when vertical, HH:mm when horizontal. Configurable date, icon,
// seconds and pill background (Config.bar.clock.*).
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property bool vertical: true

    signal clicked

    readonly property bool use12h: screenCfg.bar.clockFormat === "12h"
    readonly property bool withDate: screenCfg.bar.showDate || screenCfg.bar.clockFormat === "with date"
    readonly property bool showIcon: screenCfg.bar.clock.showIcon
    readonly property bool showSeconds: screenCfg.bar.clock.showSeconds
    readonly property bool background: screenCfg.bar.clock.background
    readonly property int capsuleThickness: 44
    readonly property int paddingX: root.background ? (root.vertical ? 5 : 12) : 0
    readonly property int paddingY: root.background ? 8 : 0
    readonly property real contentWidth: root.vertical ? verticalContent.implicitWidth : horizontalContent.implicitWidth
    readonly property real contentHeight: root.vertical ? verticalContent.implicitHeight : horizontalContent.implicitHeight

    readonly property int hour: use12h ? (clock.hours % 12 || 12) : clock.hours
    readonly property string hh: (hour < 10 ? "0" : "") + hour
    readonly property string mm: (clock.minutes < 10 ? "0" : "") + clock.minutes
    readonly property string ss: (clock.seconds < 10 ? "0" : "") + clock.seconds
    readonly property string suffix: clock.hours < 12 ? "AM" : "PM"
    readonly property string dateText: Qt.formatDate(clock.date, "ddd d")

    readonly property int timeSize: 18

    implicitWidth: root.vertical
        ? Math.max(root.background ? root.capsuleThickness : 24, Math.ceil(root.contentWidth) + root.paddingX * 2)
        : Math.ceil(root.contentWidth) + root.paddingX * 2
    implicitHeight: root.vertical
        ? Math.ceil(root.contentHeight) + root.paddingY * 2
        : Math.max(root.background ? root.capsuleThickness : 0, Math.ceil(root.contentHeight) + root.paddingY * 2)

    // Same capsule color and thickness as the tray and status capsules.
    color: root.background ? Colors.surface_container_high : "transparent"
    radius: root.background ? root.capsuleThickness / 2 : 18

    Behavior on color {
        CAnim {}
    }
    Behavior on radius {
        Anim {
            type: Anim.DefaultEffects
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
            font.family: screenTokens.fonts.ui
            font.pixelSize: 10
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.hh
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: root.timeSize
            font.weight: Font.Medium
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.mm
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: root.timeSize
            font.weight: Font.Medium
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.showSeconds
            text: root.showSeconds ? root.ss : ""
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: 11
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.use12h
            text: root.use12h ? root.suffix : ""
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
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
            font.family: screenTokens.fonts.ui
            font.pixelSize: root.timeSize
            font.weight: Font.Medium
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showSeconds
            text: root.showSeconds ? ":" + root.ss : ""
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.mono
            font.pixelSize: 11
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.use12h
            text: root.use12h ? root.suffix : ""
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: 10
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.withDate
            text: root.withDate ? root.dateText : ""
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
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
