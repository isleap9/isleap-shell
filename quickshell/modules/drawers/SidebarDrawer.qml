import QtQuick
import qs.components
import qs.config
import qs.services
import qs.modules.drawers.sidebar

// Full-height right-edge notification sidebar content card. The frame cutout
// shrinks to make the surface band; this component draws the inset card and
// exposes hover state for the edge sensor beside the drawer.
Item {
    id: root

    property string screenName: ""
    readonly property var screenTokens: Appearance.forScreen(screenName)
    property real cutoutX: 0
    property real cutoutY: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property real progress: 0
    property bool active: false

    anchors.fill: parent

    readonly property real contentPadding: 12
    readonly property real sidebarWidth: Drawers.sidebarWidth
    readonly property real areaWidth: Math.max(0, root.sidebarWidth * Math.max(0, Math.min(1, root.progress)))
    readonly property real fullContentWidth: Math.max(0, root.sidebarWidth - root.contentPadding * 2)
    readonly property bool contentHovered: root.active && root.visible && sidebarHover.hovered

    visible: root.areaWidth > 0.0001 && (root.cutoutBottom - root.cutoutY) > 0.01

    Item {
        id: hoverArea

        x: root.cutoutRight
        y: 0
        width: Math.max(0, root.width - root.cutoutRight)
        height: root.height
        enabled: root.active

        HoverHandler {
            id: sidebarHover
        }
    }

    Item {
        id: clip

        visible: root.progress > 0.0001
        opacity: Math.min(1, Math.max(0, root.progress))
        x: root.cutoutRight + root.contentPadding
        y: root.cutoutY + root.contentPadding
        width: Math.max(0, root.areaWidth - root.contentPadding * 2)
        height: Math.max(0, root.cutoutBottom - root.cutoutY - root.contentPadding * 2)
        clip: true

        StyledRect {
            x: parent.width - width
            y: 0
            width: root.fullContentWidth
            height: parent.height
            radius: root.screenTokens.radii.card
            color: Colors.surface_container

            Sidebar {
                anchors.fill: parent
                anchors.margins: 12
                active: root.active
            }
        }
    }
}
