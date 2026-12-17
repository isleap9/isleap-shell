import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../../services/PopoutHelpers.js" as Helpers

// Active window app icon with an optional app/window title. Titles rotate
// along vertical bars and sit beside the icon on horizontal bars.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property bool vertical: true
    property bool hovered: false
    property Item anchorRoot: null

    signal popoutRequested(string name, real x, real y)

    readonly property string popoutMode: Helpers.activeWindowPopoutMode(root.screenCfg)

    readonly property bool showTitle: screenCfg.bar.activeWindow.showTitle
    readonly property bool titleVisible: root.showTitle
        && (!screenCfg.bar.activeWindow.showOnHover || root.hovered)
    readonly property bool inverted: screenCfg.bar.activeWindow.inverted
    readonly property bool compact: screenCfg.bar.activeWindow.compact
    readonly property int maxTitleLength: root.vertical ? 180 : 200

    readonly property string rawTitle: Hypr.activeTitle.length > 0 ? Hypr.activeTitle : "Desktop"
    readonly property string title: {
        if (!root.compact)
            return root.rawTitle;
        const parts = root.rawTitle.split(/\s+[\-\u2013\u2014]\s+/);
        return parts.length > 1 ? parts[parts.length - 1].trim() : root.rawTitle;
    }

    readonly property int labelWidth: Math.min(root.maxTitleLength, Math.ceil(titleMetrics.advanceWidth))

    implicitWidth: root.vertical
        ? 36
        : 36 + (root.titleVisible ? 8 + root.labelWidth : 0)
    implicitHeight: root.vertical
        ? 36 + (root.titleVisible ? 6 + root.labelWidth : 0)
        : 36

    Behavior on implicitWidth {
        Anim {}
    }
    Behavior on implicitHeight {
        Anim {}
    }

    TextMetrics {
        id: titleMetrics
        text: root.title
        font.family: screenTokens.fonts.ui
        font.pixelSize: 13
        font.weight: screenTokens.fonts.weightMedium
    }

    HoverHandler {
        onHoveredChanged: root.hovered = hovered
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.popoutMode !== "off"
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const p = root.mapToItem(root.anchorRoot || root, root.width / 2, root.height / 2);
            root.popoutRequested("activewindow", p.x, p.y);
        }
    }

    component AppIcon: StyledRect {
        width: 36
        height: 36
        color: Colors.secondary_container
        radius: screenTokens.radii.small

        Image {
            id: appIcon
            anchors.centerIn: parent
            width: 20
            height: 20
            source: Hypr.activeIcon ? Quickshell.iconPath(Hypr.activeIcon, true) : ""
            sourceSize.width: 40
            sourceSize.height: 40
            fillMode: Image.PreserveAspectFit
            smooth: true
            visible: status === Image.Ready && source != ""
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: !appIcon.visible
            icon: "apps"
            size: 20
            color: Colors.on_secondary_container
        }
    }

    Row {
        visible: !root.vertical
        anchors.centerIn: parent
        spacing: 8
        layoutDirection: root.inverted ? Qt.RightToLeft : Qt.LeftToRight

        AppIcon {}

        Text {
            id: horizontalTitle

            anchors.verticalCenter: parent.verticalCenter
            visible: root.titleVisible
            width: root.labelWidth
            text: root.title
            elide: Text.ElideRight
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: 13
            font.weight: screenTokens.fonts.weightMedium

            Behavior on text {
                SequentialAnimation {
                    Anim {
                        target: horizontalTitle
                        property: "opacity"
                        to: 0
                        type: Anim.FastEffects
                    }
                    PropertyAction {}
                    Anim {
                        target: horizontalTitle
                        property: "opacity"
                        to: 1
                        type: Anim.DefaultEffects
                    }
                }
            }
        }
    }

    Column {
        visible: root.vertical
        anchors.centerIn: parent
        spacing: 6

        AppIcon {}

        Item {
            visible: root.titleVisible
            anchors.horizontalCenter: parent.horizontalCenter
            width: 20
            height: root.titleVisible ? root.labelWidth : 0

            Behavior on height {
                Anim {}
            }

            Text {
                id: verticalTitle

                anchors.centerIn: parent
                width: root.labelWidth
                height: 20
                text: root.title
                elide: Text.ElideRight
                rotation: root.inverted ? 270 : 90
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: 13
                font.weight: screenTokens.fonts.weightMedium

                Behavior on text {
                    SequentialAnimation {
                        Anim {
                            target: verticalTitle
                            property: "opacity"
                            to: 0
                            type: Anim.FastEffects
                        }
                        PropertyAction {}
                        Anim {
                            target: verticalTitle
                            property: "opacity"
                            to: 1
                            type: Anim.DefaultEffects
                        }
                    }
                }
            }
        }
    }
}
