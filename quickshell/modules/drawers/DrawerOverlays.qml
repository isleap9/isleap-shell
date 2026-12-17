import QtQuick
import qs.config
import qs.services

// Frame-attached notification toasts, status toasts, OSD, utilities/sidebar
// drawers and their mask regions for Frame.
Item {
    id: root

    anchors.fill: parent

    property string screenName: ""
    property bool isTarget: false
    property real cutoutX: 0
    property real cutoutY: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property real edgeBottom: 12
    property real edgeRight: 12
    property bool screenFocused: true

    readonly property var screenCfg: Config.forScreen(screenName)
    readonly property bool notificationsBottomRight: {
        const position = String(root.screenCfg.notifications.position || "");
        return position.indexOf("bottom") !== -1 && position.indexOf("right") !== -1;
    }

    readonly property alias toastsMaskX: toasts.maskX
    readonly property alias toastsMaskY: toasts.maskY
    readonly property alias toastsMaskWidth: toasts.maskWidth
    readonly property alias toastsMaskHeight: toasts.maskHeight
    readonly property alias osdMaskX: osd.maskX
    readonly property alias osdMaskY: osd.maskY
    readonly property alias osdMaskWidth: osd.maskWidth
    readonly property alias osdMaskHeight: osd.maskHeight
    readonly property alias utilitiesMaskX: utilitiesDrawer.maskX
    readonly property alias utilitiesMaskY: utilitiesDrawer.maskY
    readonly property alias utilitiesMaskWidth: utilitiesDrawer.maskWidth
    readonly property alias utilitiesMaskHeight: utilitiesDrawer.maskHeight
    readonly property alias statusToastsMaskX: statusToasts.maskX
    readonly property alias statusToastsMaskY: statusToasts.maskY
    readonly property alias statusToastsMaskWidth: statusToasts.maskWidth
    readonly property alias statusToastsMaskHeight: statusToasts.maskHeight
    readonly property real osdWidth: osd.fullWidth
    readonly property real osdHeight: osd.fullHeight

    UtilitiesDrawer {
        id: utilitiesDrawer
        screenName: root.screenName
        cutoutLeft: root.cutoutX
        cutoutTop: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        progress: root.isTarget ? Drawers.utilitiesProgress : 0
        active: root.isTarget && Drawers.current === "utilities"
    }

    SidebarDrawer {
        id: sidebarDrawer
        screenName: root.screenName
        cutoutX: root.cutoutX
        cutoutY: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        progress: root.isTarget ? Drawers.sidebarProgress : 0
        active: root.isTarget && Drawers.current === "sidebar"
    }

    SidebarUtilitiesSensors {
        screenName: root.screenName
        cutoutX: root.cutoutX
        cutoutY: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        cutoutWidth: Math.max(0, root.cutoutRight - root.cutoutX)
        cutoutHeight: Math.max(0, root.cutoutBottom - root.cutoutY)
        edgeBottom: root.edgeBottom
        edgeRight: root.edgeRight
        utilitiesContentHovered: utilitiesDrawer.contentHovered
        sidebarContentHovered: sidebarDrawer.contentHovered
    }

    Toasts {
        id: toasts
        cutoutLeft: root.cutoutX
        cutoutTop: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        screenFocused: root.screenFocused
        bottomLift: root.notificationsBottomRight && utilitiesDrawer.areaHeight > 0 ? utilitiesDrawer.areaHeight : 0
    }

    StatusToasts {
        id: statusToasts
        cutoutLeft: root.cutoutX
        cutoutTop: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        screenFocused: root.screenFocused
        bottomLift: utilitiesDrawer.areaHeight
            + (root.notificationsBottomRight && toasts.showing ? toasts.panelHeight + 12 : 0)
    }

    Osd {
        id: osd
        cutoutX: root.cutoutX
        cutoutY: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        screenFocused: root.screenFocused
    }
}
