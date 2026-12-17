import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Effects
import qs.config
import qs.services
import qs.components
import "../../services/BackgroundLayout.js" as BackgroundLayout

// Desktop clock anchored inside the frame cutout. Shows large hour and minute
// digits, an optional AM/PM marker when the user prefers a 12-hour clock, and a
// letter-spaced month/day/weekday column. Optional plate and soft shadow.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property var cutout: null

    readonly property real clockScale: Math.max(0.25, Number(screenCfg.background.desktopClock.scale) || 1)
    readonly property bool useContainer: BackgroundLayout.clockUseContainerColors(
        screenCfg.appearance.mode,
        screenCfg.background.desktopClock.invertColors
    )
    readonly property color primaryColor: root.useContainer ? Colors.primary_container : Colors.primary
    readonly property color secondaryColor: root.useContainer ? Colors.secondary_container : Colors.secondary
    readonly property color tertiaryColor: root.useContainer ? Colors.tertiary_container : Colors.tertiary
    readonly property real platePadding: screenTokens.spacing.lg * 2 * root.clockScale

    implicitWidth: content.implicitWidth + root.platePadding
    implicitHeight: content.implicitHeight + root.platePadding
    width: implicitWidth
    height: implicitHeight

    readonly property var anchor: BackgroundLayout.clockAnchor(
        screenCfg.background.desktopClock.position,
        root.cutout,
        root.implicitWidth,
        root.implicitHeight,
        24 * root.clockScale
    )
    x: root.anchor.x
    y: root.anchor.y

    Behavior on x {
        Anim { type: Anim.DefaultSpatial }
    }
    Behavior on y {
        Anim { type: Anim.DefaultSpatial }
    }

    Item {
        id: shadowHost

        anchors.fill: parent
        layer.enabled: screenCfg.background.desktopClock.enabled
            && screenCfg.background.desktopClock.shadow.enabled
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Colors.shadow
            shadowOpacity: Math.max(0, Math.min(1, Number(screenCfg.background.desktopClock.shadow.opacity) || 0))
            shadowBlur: Math.max(0, Math.min(1, Number(screenCfg.background.desktopClock.shadow.blur) || 0))
        }

        StyledRect {
            id: plate

            anchors.fill: parent
            visible: screenCfg.background.desktopClock.background.enabled
            radius: screenTokens.radii.cardLarge * root.clockScale
            color: Colors.surface
            opacity: Math.max(0, Math.min(1, Number(screenCfg.background.desktopClock.background.opacity) || 0))
        }

        RowLayout {
            id: content

            anchors.centerIn: parent
            spacing: screenTokens.spacing.lg * root.clockScale

            RowLayout {
                spacing: 0
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: Time.hourStr
                    color: root.primaryColor
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 72 * root.clockScale
                    font.weight: Font.Bold
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: ":"
                    color: root.tertiaryColor
                    opacity: 0.8
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 72 * root.clockScale
                    font.weight: Font.Bold
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: -10 * root.clockScale
                }

                Text {
                    text: Time.minuteStr
                    color: root.secondaryColor
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 72 * root.clockScale
                    font.weight: Font.Bold
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    visible: Units.twelveHourClock
                    text: Time.amPmStr
                    color: root.secondaryColor
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 20 * root.clockScale
                    font.weight: Font.Medium
                    Layout.alignment: Qt.AlignTop
                    Layout.leftMargin: 4 * root.clockScale
                    Layout.topMargin: screenTokens.spacing.sm * root.clockScale
                }
            }

            Rectangle {
                Layout.preferredWidth: 4 * root.clockScale
                Layout.fillHeight: true
                Layout.topMargin: screenTokens.spacing.lg * root.clockScale
                Layout.bottomMargin: screenTokens.spacing.lg * root.clockScale
                radius: width / 2
                color: root.primaryColor
                opacity: 0.8
                antialiasing: true
            }

            ColumnLayout {
                spacing: 0
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: new Date(Time.date).toLocaleString("en-US", { month: "long" }).toUpperCase()
                    color: root.secondaryColor
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 22 * root.clockScale
                    font.weight: Font.Bold
                    font.letterSpacing: 4 * root.clockScale
                }

                Text {
                    text: String(Time.date.getDate()).padStart(2, "0")
                    color: root.primaryColor
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 48 * root.clockScale
                    font.weight: Font.Medium
                    font.letterSpacing: 2 * root.clockScale
                }

                Text {
                    text: new Date(Time.date).toLocaleString("en-US", { weekday: "long" })
                    color: root.secondaryColor
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 16 * root.clockScale
                    font.weight: Font.Normal
                    font.letterSpacing: 2 * root.clockScale
                }
            }
        }
    }
}
